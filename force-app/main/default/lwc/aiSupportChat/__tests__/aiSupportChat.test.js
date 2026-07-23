import { createElement } from 'lwc';
import AiSupportChat from 'c/aiSupportChat';
import processMessage from '@salesforce/apex/CaseSentimentController.processMessage';

jest.mock(
    '@salesforce/apex/CaseSentimentController.processMessage',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

describe('c-ai-support-chat', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('sends a message and renders the bot reply', async () => {
        processMessage.mockResolvedValue({
            reply: 'Thanks for reaching out!',
            sentiment: 'Positive',
            urgency: 1,
            caseCreated: false,
            caseNumber: null,
            caseId: null
        });

        const element = createElement('c-ai-support-chat', { is: AiSupportChat });
        document.body.appendChild(element);

        const input = element.shadowRoot.querySelector('lightning-input');
        input.value = 'Thanks, great support!';
        input.dispatchEvent(new CustomEvent('change'));

        const button = element.shadowRoot.querySelector('lightning-button');
        button.click();

        await Promise.resolve();
        await Promise.resolve();

        expect(processMessage).toHaveBeenCalledWith(
            expect.objectContaining({ message: 'Thanks, great support!' })
        );

        const messageEls = element.shadowRoot.querySelectorAll('.message-text');
        const texts = Array.from(messageEls).map((el) => el.textContent);
        expect(texts).toContain('Thanks, great support!');
        expect(texts).toContain('Thanks for reaching out!');
    });

    it('shows a case badge when a case is created', async () => {
        processMessage.mockResolvedValue({
            reply: 'Case #00001234 has been created for you.',
            sentiment: 'Negative',
            urgency: 4,
            caseCreated: true,
            caseNumber: '00001234',
            caseId: '500XXXXXXXXXXXXAAA'
        });

        const element = createElement('c-ai-support-chat', { is: AiSupportChat });
        document.body.appendChild(element);

        const input = element.shadowRoot.querySelector('lightning-input');
        input.value = 'This is broken and unacceptable!';
        input.dispatchEvent(new CustomEvent('change'));
        element.shadowRoot.querySelector('lightning-button').click();

        await Promise.resolve();
        await Promise.resolve();

        const badge = element.shadowRoot.querySelector('lightning-badge');
        expect(badge.label).toBe('Case #00001234');
    });
});
