import { LightningElement } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

import searchEmployers from '@salesforce/apex/EmployerSearchController.searchEmployers';

const COLUMNS = [
    {
        label: 'Employer Name',
        fieldName: 'Name',
        type: 'button',
        sortable: true,
        typeAttributes: {
            label: { fieldName: 'Name' },
            name: 'view',
            variant: 'base'
        }
    },
    {
        label: 'Domain',
        fieldName: 'Domain',
        type: 'url',
        sortable: true
    },
    {
        label: 'Industry',
        fieldName: 'Industry',
        type: 'text',
        sortable: true
    },
    {
        label: 'Billing City',
        fieldName: 'BillingCity',
        type: 'text',
        sortable: true
    }
];

export default class EmployerSearch extends NavigationMixin(
    LightningElement
) {
    name = '';
    domain = '';
    industry = '';
    billingCity = '';

    employers = [];
    columns = COLUMNS;

    pageNumber = 1;
    pageSize = 10;
    totalRecords = 0;
    totalPages = 0;

    sortBy = 'Name';
    sortDirection = 'ASC';

    isLoading = false;
    errorMessage = '';

    connectedCallback() {
        this.search();
    }

    handleNameChange(event) {
        this.name = event.target.value;
    }

    handleDomainChange(event) {
        this.domain = event.target.value;
    }

    handleIndustryChange(event) {
        this.industry = event.target.value;
    }

    handleBillingCityChange(event) {
        this.billingCity = event.target.value;
    }

    async loadEmployers(
        navigation = 'FIRST',
        cursorRecord = null
    ) {

        this.isLoading = true;
        this.errorMessage = '';

        try {

            const response = await searchEmployers({

                name: this.name,
                domain: this.domain,
                industry: this.industry,
                billingCity: this.billingCity,

                pageNumber: this.pageNumber,
                sortBy: this.sortBy,
                sortDirection: this.sortDirection,

                navigation: navigation,

                cursorValue: cursorRecord
                    ? cursorRecord[this.sortBy]
                    : null,

                cursorId: cursorRecord
                    ? cursorRecord.Id
                    : null
            });

            this.employers = response.employers;
            this.totalRecords = response.totalRecords;
            this.totalPages = response.totalPages;
            this.pageNumber = response.currentPage;
            this.pageSize = response.pageSize;

        } catch (error) {

            this.employers = [];

            this.errorMessage =
                error.body?.message ||
                'Something went wrong while searching employers.';

            console.error(error);

        } finally {

            this.isLoading = false;
        }
    }

    search() {
        this.pageNumber = 1;
        this.loadEmployers('FIRST');
    }

    handleFirst() {
        if (this.pageNumber > 1) {
            this.loadEmployers('FIRST');
        }
    }

    handlePrevious() {

        if (this.pageNumber <= 1 || !this.employers.length) {
            return;
        }

        const firstRecord = this.employers[0];

        this.pageNumber--;

        this.loadEmployers('PREVIOUS', firstRecord);
    }

    handleNext() {

        if (this.pageNumber >= this.totalPages ||
            !this.employers.length) {
            return;
        }

        const lastRecord =
            this.employers[this.employers.length - 1];

        this.pageNumber++;

        this.loadEmployers('NEXT', lastRecord);
    }

    handleLast() {

        if (this.pageNumber < this.totalPages) {
            this.loadEmployers('LAST');
        }
    }

    handleSort(event) {

        this.sortBy = event.detail.fieldName;

        this.sortDirection =
            event.detail.sortDirection.toUpperCase();

        this.pageNumber = 1;

        this.loadEmployers('FIRST');
    }

    // Open employer record
    handleRowAction(event) {

        const employerId = event.detail.row.Id;

        this[NavigationMixin.Navigate]({

            type: 'standard__recordPage',

            attributes: {
                recordId: employerId,
                objectApiName: 'Account',
                actionName: 'view'
            }

        });
    }

    // Pagination button states
    get isFirstPage() {
        return this.pageNumber <= 1 || this.isLoading;
    }

    get isLastPage() {
        return this.pageNumber >= this.totalPages ||
            this.totalPages === 0 ||
            this.isLoading;
    }

    get pageInformation() {
        return `Page ${this.pageNumber} of ${this.totalPages}`;
    }

    get hasResults() {
        return this.employers.length > 0;
    }

    get hasNoResults() {
        return !this.isLoading &&
            this.employers.length === 0 &&
            !this.errorMessage;
    }
}
