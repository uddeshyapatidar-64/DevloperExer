import { LightningElement, api, wire } from 'lwc';
import getConsultantSummary from '@salesforce/apex/ConsultantSummaryController.getConsultantSummary';

/**
 * Displays a read-only grid of Consultant__c fields driven by a configurable Field Set.
 */
export default class ConsultantSummary extends LightningElement {
    @api recordId;
    @api title = 'Consultant Summary';
    @api showHeader = false;
    @api columns = 2;
    @api fieldSetName = 'Consultant_Summary';

    fields = [];
    error;
    isLoading = true;

    /**
     * Loads Consultant fields from Apex whenever recordId or fieldSetName changes.
     */
    @wire(getConsultantSummary, { recordId: '$recordId', fieldSetName: '$fieldSetName' })
    wiredConsultantSummary({ data, error }) {
        this.isLoading = false;
        if (data) {
            this.error = undefined;
            this.fields = data.fields.map(field => ({
                key: field.fieldName,
                label: field.label,
                value: field.value == null ? '—' : String(field.value)
            }));
        } else if (error) {
            this.fields = [];
            this.error = Array.isArray(error.body)
                ? error.body.map(e => e.message).join(', ')
                : (error.body?.message || error.message || 'Unable to load Consultant data.');
        }
    }

    get gridStyle() {
        const cols = Math.min(3, Math.max(1, Number(this.columns) || 2));
        return `grid-template-columns: repeat(${cols}, minmax(0, 1fr));`;
    }

    get hasFields() {
        return this.fields.length > 0;
    }
}
