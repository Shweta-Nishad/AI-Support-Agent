import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import getMyCases from '@salesforce/apex/CaseSentimentController.getMyCases';

const COLUMNS = [
    { label: 'Case #', fieldName: 'CaseNumber' },
    { label: 'Subject', fieldName: 'Subject' },
    { label: 'Status', fieldName: 'Status' },
    { label: 'Priority', fieldName: 'AI_Priority__c' },
    { label: 'Escalated', fieldName: 'Needs_Escalation__c', type: 'boolean' },
    { label: 'Created', fieldName: 'CreatedDate', type: 'date' }
];

export default class MyCaseTracker extends LightningElement {
    @api recordId; // Contact Id when placed on an Experience Cloud profile/case page

    columns = COLUMNS;
    cases = [];
    error;
    wiredCasesResult;

    @wire(getMyCases, { contactId: '$recordId' })
    wiredCases(result) {
        this.wiredCasesResult = result;
        if (result.data) {
            this.cases = result.data;
            this.error = undefined;
        } else if (result.error) {
            this.error = result.error;
            this.cases = [];
        }
    }

    get hasCases() {
        return this.cases && this.cases.length > 0;
    }

    handleRefresh() {
        refreshApex(this.wiredCasesResult);
    }
}
