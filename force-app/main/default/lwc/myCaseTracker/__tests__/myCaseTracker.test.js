import { createElement } from 'lwc';
import MyCaseTracker from 'c/myCaseTracker';
import getMyCases from '@salesforce/apex/CaseSentimentController.getMyCases';

jest.mock(
    '@salesforce/apex/CaseSentimentController.getMyCases',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

describe('c-my-case-tracker', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('renders a datatable when cases are returned', async () => {
        getMyCases.mockResolvedValue([
            { Id: '500000000000001AAA', CaseNumber: '00001001', Subject: 'Test', Status: 'New' }
        ]);

        const element = createElement('c-my-case-tracker', { is: MyCaseTracker });
        document.body.appendChild(element);

        await Promise.resolve();

        const table = element.shadowRoot.querySelector('lightning-datatable');
        expect(table).not.toBeNull();
    });

    it('shows empty state when there are no cases', async () => {
        getMyCases.mockResolvedValue([]);

        const element = createElement('c-my-case-tracker', { is: MyCaseTracker });
        document.body.appendChild(element);

        await Promise.resolve();

        const emptyText = element.shadowRoot.querySelector('p');
        expect(emptyText.textContent).toContain('No cases found');
    });
});
