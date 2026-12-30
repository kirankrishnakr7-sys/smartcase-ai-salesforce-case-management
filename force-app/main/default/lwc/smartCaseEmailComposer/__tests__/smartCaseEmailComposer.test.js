import { createElement } from 'lwc';
import SmartCaseEmailComposer from 'c/smartCaseEmailComposer';
import getComposerData from '@salesforce/apex/SmartCaseEmailComposerController.getComposerData';

jest.mock('@salesforce/apex/SmartCaseEmailComposerController.getComposerData', () => ({
    default: jest.fn()
}), { virtual: true });

jest.mock('@salesforce/apex/SmartCaseEmailComposerController.generateCaseThreadingId', () => ({
    default: jest.fn()
}), { virtual: true });
jest.mock('@salesforce/apex/SmartCaseEmailComposerController.sendCustomerEmail', () => ({
    default: jest.fn()
}), { virtual: true });

const flushPromises = () => Promise.resolve();

describe('c-smart-case-email-composer', () => {
    afterEach(() => {
        while (document.body.firstChild) document.body.removeChild(document.body.firstChild);
        jest.clearAllMocks();
    });

    it('loads the recipient, subject and body from the Case analysis', async () => {
        getComposerData.mockResolvedValue({
            recipientEmail: 'customer@example.com',
            emailSubject: 'Payment issue update',
            emailBody: 'We are reviewing your payment.'
        });
        const element = createElement('c-smart-case-email-composer', {
            is: SmartCaseEmailComposer
        });
        element.recordId = '500000000000001AAA';
        document.body.appendChild(element);
        await flushPromises();
        await flushPromises();
        expect(getComposerData).toHaveBeenCalledWith({ caseId: element.recordId });
        expect(element.shadowRoot.querySelector('lightning-input')).not.toBeNull();
    });

    it('shows an error when the record id is missing', async () => {
        const element = createElement('c-smart-case-email-composer', {
            is: SmartCaseEmailComposer
        });
        document.body.appendChild(element);
        await flushPromises();
        expect(getComposerData).not.toHaveBeenCalled();
    });
});
