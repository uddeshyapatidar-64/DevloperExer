import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class ConsultantForm extends NavigationMixin(LightningElement) {

    @api recordId;

    get formTitle() {
        return this.recordId ? 'Edit Consultant' : 'New Consultant';
    }

    handleSuccess(event) {

        const savedRecordId = event.detail.id;

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: this.recordId
                    ? 'Consultant updated successfully.'
                    : 'Consultant created successfully.',
                variant: 'success'
            })
        );

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: savedRecordId,
                objectApiName: 'Consultant__c',
                actionName: 'view'
            }
        });
    }

    handleError(event) {

        console.error('Consultant save error:', event.detail);

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error',
                message: 'Please correct the errors and try again.',
                variant: 'error'
            })
        );
    }
}