public with sharing class SmartCaseEmailComposerController {

    // Uses the running Salesforce user's email; configure it to match the Gmail OAuth account.
    private static String getSenderEmail() {
        return UserInfo.getUserEmail();
    }

    private static final String GMAIL_ENDPOINT =
        'callout:Google_Gmail_API/gmail/v1/users/me/messages/send';

    public class ComposerData {
        @AuraEnabled public Id caseId;
        @AuraEnabled public String caseNumber;
        @AuraEnabled public String recipientEmail;
        @AuraEnabled public String emailSubject;
        @AuraEnabled public String emailBody;
    }

    @AuraEnabled(cacheable=true)
    public static ComposerData getComposerData(Id caseId) {

        Case caseRecord = [
            SELECT Id, CaseNumber, SuppliedEmail,
                   ContactId, Contact.Email
            FROM Case
            WHERE Id = :caseId
            LIMIT 1
        ];

        List<Case_AI_Analysis__c> analyses = [
            SELECT AI_Response_Draft__c, AI_Email_Subject__c
            FROM Case_AI_Analysis__c
            WHERE Case__c = :caseId
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        ComposerData result = new ComposerData();

        result.caseId = caseRecord.Id;
        result.caseNumber = caseRecord.CaseNumber;

        result.recipientEmail =
            caseRecord.ContactId != null &&
            caseRecord.Contact.Email != null
            ? caseRecord.Contact.Email
            : caseRecord.SuppliedEmail;

        if (!analyses.isEmpty()) {
            result.emailBody = analyses[0].AI_Response_Draft__c;
        }

        result.emailSubject =
            !analyses.isEmpty() &&
            !String.isBlank(analyses[0].AI_Email_Subject__c)
            ? analyses[0].AI_Email_Subject__c
            : 'Re: Case ' + caseRecord.CaseNumber;

        return result;
    }

    // Generate the threading identifier in a separate transaction.
    @AuraEnabled
    public static String generateCaseThreadingId(Id caseId) {

        if (caseId == null) {
            throw new AuraHandledException('Case ID is required.');
        }

        return Cases.generateThreadingMessageId(caseId);
    }

    private static List<String> parseEmails(String addresses) {

        List<String> result = new List<String>();

        if (!String.isBlank(addresses)) {
            for (String address : addresses.split('[,;]')) {
                if (!String.isBlank(address)) {
                    result.add(address.trim());
                }
            }
        }

        return result;
    }

    private static String wrapBase64(String value) {

        List<String> lines = new List<String>();

        for (Integer i = 0; i < value.length(); i += 76) {
            Integer endPosition = Math.min(i + 76, value.length());
            lines.add(value.substring(i, endPosition));
        }

        return String.join(lines, '\r\n');
    }

    private static void validateHeader(String value) {

        if (value != null &&
            (value.contains('\r') || value.contains('\n'))) {

            throw new AuraHandledException(
                'Invalid email header value.'
            );
        }
    }

    @AuraEnabled
    public static String sendCustomerEmail(
        Id caseId,
        String recipientEmail,
        String ccEmails,
        String bccEmails,
        String emailSubject,
        String emailBody,
        String threadingMessageId
    ) {

        if (caseId == null) {
            throw new AuraHandledException('Case ID is required.');
        }

        List<String> toAddresses = parseEmails(recipientEmail);
        List<String> ccAddresses = parseEmails(ccEmails);
        List<String> bccAddresses = parseEmails(bccEmails);

        if (toAddresses.isEmpty()) {
            throw new AuraHandledException(
                'Recipient email is required.'
            );
        }

        if (String.isBlank(emailSubject) ||
            String.isBlank(emailBody)) {

            throw new AuraHandledException(
                'Email subject and body are required.'
            );
        }

        if (String.isBlank(threadingMessageId)) {
            throw new AuraHandledException(
                'Case threading identifier is missing. Try sending again.'
            );
        }

        validateHeader(emailSubject);

        for (String address : toAddresses) {
            validateHeader(address);
        }

        for (String address : ccAddresses) {
            validateHeader(address);
        }

        for (String address : bccAddresses) {
            validateHeader(address);
        }

        // Retrieve the latest inbound message for reply threading.
        List<EmailMessage> inboundMessages = [
            SELECT MessageIdentifier
            FROM EmailMessage
            WHERE ParentId = :caseId
            AND Incoming = true
            AND MessageIdentifier != null
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        // Build RFC email headers.
        List<String> mimeHeaders = new List<String>();

        String senderEmail = getSenderEmail();
        mimeHeaders.add('From: ' + senderEmail);
        mimeHeaders.add('To: ' + String.join(toAddresses, ', '));

        if (!ccAddresses.isEmpty()) {
            mimeHeaders.add(
                'Cc: ' + String.join(ccAddresses, ', ')
            );
        }

        if (!bccAddresses.isEmpty()) {
            mimeHeaders.add(
                'Bcc: ' + String.join(bccAddresses, ', ')
            );
        }

        String encodedSubject =
            EncodingUtil.base64Encode(
                Blob.valueOf(emailSubject)
            );

        mimeHeaders.add(
            'Subject: =?UTF-8?B?' + encodedSubject + '?='
        );

        // Salesforce Case threading identifier.
        String referencesHeader = threadingMessageId;
        mimeHeaders.add('Message-ID: ' + threadingMessageId);

        if (!inboundMessages.isEmpty()) {

            String previousMessageId =
                inboundMessages[0].MessageIdentifier;

            mimeHeaders.add(
                'In-Reply-To: ' + previousMessageId
            );

            referencesHeader =
                previousMessageId + ' ' + threadingMessageId;
        }

        mimeHeaders.add('References: ' + referencesHeader);
        mimeHeaders.add('MIME-Version: 1.0');
        mimeHeaders.add(
            'Content-Type: text/plain; charset=UTF-8'
        );
        mimeHeaders.add('Content-Transfer-Encoding: base64');

        // Encode the email body.
        String encodedBody = wrapBase64(
            EncodingUtil.base64Encode(
                Blob.valueOf(emailBody)
            )
        );

        String mimeMessage =
            String.join(mimeHeaders, '\r\n') +
            '\r\n\r\n' +
            encodedBody;

        // Gmail API requires Base64 URL-safe encoding.
        String rawMessage =
            EncodingUtil.base64Encode(
                Blob.valueOf(mimeMessage)
            );

        rawMessage = rawMessage
            .replace('+', '-')
            .replace('/', '_')
            .replace('=', '');

        HttpRequest request = new HttpRequest();

        request.setEndpoint(GMAIL_ENDPOINT);
        request.setMethod('POST');
        request.setHeader(
            'Content-Type',
            'application/json'
        );

        request.setTimeout(120000);

        request.setBody(
            JSON.serialize(
                new Map<String, Object>{
                    'raw' => rawMessage
                }
            )
        );

        // Gmail API callout happens before Salesforce DML.
        Http http = new Http();
        HttpResponse response = http.send(request);

        if (response.getStatusCode() != 200) {

            throw new AuraHandledException(
                'Gmail API sending failed. HTTP ' +
                response.getStatusCode() +
                ': ' + response.getBody()
            );
        }

        Map<String, Object> gmailResponse =
            (Map<String, Object>) JSON.deserializeUntyped(
                response.getBody()
            );

        String gmailMessageId =
            (String) gmailResponse.get('id');

        if (String.isBlank(gmailMessageId)) {
            throw new AuraHandledException(
                'Gmail accepted the request but returned no message ID.'
            );
        }

        // Create Salesforce outbound EmailMessage log.
        EmailMessage emailLog = new EmailMessage();

        emailLog.ParentId = caseId;
        emailLog.Incoming = false;
        emailLog.Status = '3';

        emailLog.FromAddress = senderEmail;
        emailLog.ToAddress =
            String.join(toAddresses, ';');

        if (!ccAddresses.isEmpty()) {
            emailLog.CcAddress =
                String.join(ccAddresses, ';');
        }

        if (!bccAddresses.isEmpty()) {
            emailLog.BccAddress =
                String.join(bccAddresses, ';');
        }

        emailLog.Subject = emailSubject;
        emailLog.TextBody = emailBody;

        // Used by Salesforce header-based Case threading.
        emailLog.MessageIdentifier = threadingMessageId;

        emailLog.MessageDate = System.now();

        Database.SaveResult saveResult =
            Database.insert(emailLog, false);

        if (!saveResult.isSuccess()) {

            throw new AuraHandledException(
                'Gmail accepted the email, but Salesforce logging failed: ' +
                saveResult.getErrors()[0].getMessage()
            );
        }

        // Update Case only after successful sending and logging.
        update new Case(
            Id = caseId,
            AI_Draft_Status__c = 'Sent'
        );

        return 'Email sent successfully. Gmail Message ID: ' +
            gmailMessageId;
    }
}