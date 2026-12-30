import { LightningElement, api } from 'lwc';
import getComposerData from '@salesforce/apex/SmartCaseEmailComposerController.getComposerData';
import sendCustomerEmail from '@salesforce/apex/SmartCaseEmailComposerController.sendCustomerEmail';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import generateCaseThreadingId from '@salesforce/apex/SmartCaseEmailComposerController.generateCaseThreadingId';

export default class SmartCaseEmailComposer extends LightningElement {

    @api recordId;

    recipientEmail = '';
    ccEmails = '';
    bccEmails = '';
    emailSubject = '';
    emailBody = '';

    isLoading = true;
    isSending = false;
    message = '';

    connectedCallback() {
        this.loadDraft();
    }

    async loadDraft() {
        if (!this.recordId) {
            this.showToast('Error', 'Case record ID is missing.', 'error');
            this.isLoading = false;
            return;
        }

        try {
            const data = await getComposerData({
                caseId: this.recordId
            });

            this.recipientEmail = data.recipientEmail || '';
            this.emailSubject = data.emailSubject || '';
            this.emailBody = data.emailBody || '';

        } catch (error) {
            this.showToast(
                'Error',
                this.getErrorMessage(error),
                'error'
            );
        } finally {
            this.isLoading = false;
        }
    }

    handleRecipientChange(event) {
        this.recipientEmail = event.target.value;
    }

    handleCCChange(event) {
        this.ccEmails = event.target.value;
    }

    handleBCCChange(event) {
        this.bccEmails = event.target.value;
    }

    handleSubjectChange(event) {
        this.emailSubject = event.target.value;
    }

    handleBodyChange(event) {
        this.emailBody = event.target.value;
    }

  async handleSend() {
    if (this.isSending) {
        return;
    }
    this.isSending = true;
    try {
        // Generate Salesforce Case threading identifier first.
        const threadingMessageId = await generateCaseThreadingId({
            caseId: this.recordId
        });

        // Send email through Gmail API.
        const result = await sendCustomerEmail({
            caseId: this.recordId,
            recipientEmail: this.recipientEmail,
            ccEmails: this.ccEmails,
            bccEmails: this.bccEmails,
            emailSubject: this.emailSubject,
            emailBody: this.emailBody,
            threadingMessageId: threadingMessageId
        });

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: result,
                variant: 'success'
            })
        );

    } catch (error) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Email Sending Failed',
                message: error.body?.message || error.message,
                variant: 'error'
            })
        );
    } finally {
        this.isSending = false;
    }
}

    getErrorMessage(error) {
        return error?.body?.message ||
            error?.message ||
            'An unexpected error occurred.';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}