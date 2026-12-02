import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class EmployerForm extends NavigationMixin(LightningElement) {

    @api recordId;

    get formTitle() {
        return this.recordId ? 'Edit Employer' : 'New Employer';
    }

    handleSuccess(event) {

        const savedRecordId = event.detail.id;

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: this.recordId
                    ? 'Employer updated successfully.'
                    : 'Employer created successfully.',
                variant: 'success'
            })
        );

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: savedRecordId,
                objectApiName: 'Account',
                actionName: 'view'
            }
        });
    }

    handleError(event) {

        console.error('Employer save error:', event.detail);

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error',
                message: 'Please correct the errors and try again.',
                variant: 'error'
            })
        );
    }
}