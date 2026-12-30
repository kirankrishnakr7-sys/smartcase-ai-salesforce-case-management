@IsTest
private class SmartCaseEmailComposerControllerTest {
    private class GmailSuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            System.assertEquals('POST', request.getMethod());
            System.assert(request.getEndpoint().contains('Google_Gmail_API'));
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setHeader('Content-Type', 'application/json');
            response.setBody('{"id":"mock-gmail-message-id","threadId":"mock-thread"}');
            return response;
        }
    }
    private static Case makeCase() {
        Case c = new Case(Subject='Test payment issue', Status='New', Origin='Email', SuppliedEmail='customer@example.com');
        insert c;
        return c;
    }
    @IsTest static void loadsComposerData() {
        Case c = makeCase();
        insert new Case_AI_Analysis__c(Case__c=c.Id, AI_Response_Draft__c='Draft response', AI_Email_Subject__c='Payment update');
        SmartCaseEmailComposerController.ComposerData data = SmartCaseEmailComposerController.getComposerData(c.Id);
        System.assertEquals('customer@example.com', data.recipientEmail);
        System.assertEquals('Payment update', data.emailSubject);
        System.assertEquals('Draft response', data.emailBody);
    }
    @IsTest static void generatesThreadingId() {
        Case c = makeCase();
        System.assert(!String.isBlank(SmartCaseEmailComposerController.generateCaseThreadingId(c.Id)));
    }
    @IsTest static void sendsAndLogsEmail() {
        Case c = makeCase();
        Test.setMock(HttpCalloutMock.class, new GmailSuccessMock());
        Test.startTest();
        String result = SmartCaseEmailComposerController.sendCustomerEmail(c.Id, 'customer@example.com', '', '', 'Payment update', 'We are investigating.', '<case-threading-id@example.com>');
        Test.stopTest();
        System.assert(result.contains('mock-gmail-message-id'));
        EmailMessage logged = [SELECT Id, Incoming, ToAddress, Subject, TextBody FROM EmailMessage WHERE ParentId=:c.Id AND Incoming=false LIMIT 1];
        System.assertEquals('customer@example.com', logged.ToAddress);
        System.assertEquals('Payment update', logged.Subject);
        System.assertEquals('We are investigating.', logged.TextBody);
        System.assertEquals('Sent', [SELECT AI_Draft_Status__c FROM Case WHERE Id=:c.Id].AI_Draft_Status__c);
    }
    @IsTest static void rejectsMissingRecipient() {
        Case c = makeCase();
        try {
            SmartCaseEmailComposerController.sendCustomerEmail(c.Id, '', '', '', 'Subject', 'Body', '<id@example.com>');
            System.assert(false, 'Expected recipient validation to fail.');
        } catch (AuraHandledException expected) {
            System.assert(expected.getMessage().contains('Recipient email is required'));
        }
    }
}
