import { LightningElement } from 'lwc';
import searchEmployers from '@salesforce/apex/EmployerSearchController.searchEmployers';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

/**
 * @author Uddeshya Patidar
 * @date 2026-12-03
 *
 * @description Provides employer search, sorting and server-side
 *              pagination functionality.
 */
export default class EmployerSearch extends LightningElement {

    pageSize = 10;
    filters = {
        name: '',
        domain: '',
        industry: '',
        billingCity: ''
    };

    // Employer records returned by Apex.
    employers = [];

    currentPage = 1;
    totalPages = 0;
    totalRecords = 0;

    sortField = 'Name';
    sortDirection = 'asc';

    // UI state.
    isLoading = false;
    hasSearched = false;

    columns = [
        {
            label: 'Employer Name',
            fieldName: 'recordUrl',
            type: 'url',
            sortable: true,
            typeAttributes: {
                label: { fieldName: 'Name' },
                target: '_self'
            }
        },
        {
            label: 'Domain',
            fieldName: 'Domain__c',
            type: 'text',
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

    /**
     * @description Updates a search filter.
     */
    handleFilterChange(event) {

        const field = event.target.dataset.field;

        this.filters = {
            ...this.filters,
            [field]: event.target.value
        };
    }

    /**
     * @description Starts a new search from the first page.
     */
    handleSearch() {

        this.currentPage = 1;
        this.loadEmployers();
    }

    /**
     * @description Retrieves the requested page from Apex.
     */
    async loadEmployers() {

        this.isLoading = true;

        try {

            const response = await searchEmployers({

                name: this.filters.name,
                domain: this.filters.domain,
                industry: this.filters.industry,
                billingCity: this.filters.billingCity,

                pageNumber: this.currentPage,

                sortField: this.sortField,
                sortDirection: this.sortDirection

            });

            this.employers = response.employers.map(
                employer => ({
                    ...employer,
                    recordUrl: '/' + employer.Id
                })
            );

            this.totalRecords = response.totalRecords;
            this.totalPages = response.totalPages;
            this.currentPage = response.currentPage;

            this.hasSearched = true;

        } catch (error) {

            this.employers = [];

            this.showToast(
                'Search Failed',
                error.body?.message || error.message,
                'error'
            );

        } finally {

            this.isLoading = false;
        }
    }

    /**
     * @description Handles sorting when a column is clicked.
     */
    handleSort(event) {

        this.sortField = event.detail.fieldName === 'recordUrl'
            ? 'Name'
            : event.detail.fieldName;

        this.sortDirection = event.detail.sortDirection;

        this.currentPage = 1;

        this.loadEmployers();
    }

    /**
     * @description Navigates to the first page.
     */
    handleFirst() {

        this.currentPage = 1;
        this.loadEmployers();
    }

    /**
     * @description Navigates to the previous page.
     */
    handlePrevious() {

        if (this.currentPage > 1) {

            this.currentPage--;
            this.loadEmployers();
        }
    }

    /**
     * @description Navigates to the next page.
     */
    handleNext() {

        if (this.currentPage < this.totalPages) {

            this.currentPage++;
            this.loadEmployers();
        }
    }

    /**
     * @description Navigates to the last page.
     */
    handleLast() {

        this.currentPage = this.totalPages;
        this.loadEmployers();
    }

    /**
     * @description Displays a toast notification.
     */
    showToast(title, message, variant) {

        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }

    get disablePrevious() {
        return this.isLoading || this.currentPage <= 1;
    }

    get disableNext() {
        return this.isLoading ||
            this.currentPage >= this.totalPages;
    }

    get hasRecords() {
        return this.employers.length > 0;
    }

    get showEmptyMessage() {
        return !this.isLoading && this.employers.length === 0;
    }
}
