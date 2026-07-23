import { LightningElement } from 'lwc';
import processMessage from '@salesforce/apex/CaseSentimentController.processMessage';

let messageId = 0;

export default class AiSupportChat extends LightningElement {
    currentMessage = '';
    messages = [];
    isLoading = false;
    activeCaseId = null;
    activeCaseNumber = null;

    get activeCaseLabel() {
        return this.activeCaseNumber ? `Case #${this.activeCaseNumber}` : '';
    }

    handleInputChange(event) {
        this.currentMessage = event.target.value;
    }

    handleKeyUp(event) {
        if (event.key === 'Enter') {
            this.handleSend();
        }
    }

    async handleSend() {
        const text = this.currentMessage ? this.currentMessage.trim() : '';
        if (!text || this.isLoading) {
            return;
        }

        this.addMessage(text, 'user-message');
        this.currentMessage = '';
        this.isLoading = true;

        try {
            const response = await processMessage({
                message: text,
                existingCaseId: this.activeCaseId
            });

            this.addMessage(response.reply, 'bot-message');

            if (response.caseId) {
                this.activeCaseId = response.caseId;
                this.activeCaseNumber = response.caseNumber;
            }
        } catch (error) {
            const errorMessage =
                (error && error.body && error.body.message) || 'Something went wrong. Please try again.';
            this.addMessage(errorMessage, 'bot-message error-message');
        } finally {
            this.isLoading = false;
        }
    }

    addMessage(text, cssClass) {
        messageId += 1;
        this.messages = [
            ...this.messages,
            { id: messageId, text, cssClass: `slds-p-vertical_x-small ${cssClass}` }
        ];
    }
}
