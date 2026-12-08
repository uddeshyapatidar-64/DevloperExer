import { LightningElement, api, wire } from 'lwc';
import getConsultantSummary from '@salesforce/apex/ConsultantSummaryController.getConsultantSummary';

/**
 * @author Uddeshya Patidar
 * @date 2026-12-07
 * @group General
 * @description Displays a dynamic summary of Consultant information
 *              using the selected Salesforce Field Set.
 *              Retrieves field values from Apex and displays them
 *              in a configurable grid layout.
 * @see ConsultantSummaryController
 * @see ConsultantFieldSetPicklist
 */
export default class ConsultantSummary extends LightningElement {

    /**
     * @description Stores the ID of the current record.
     *              Used to retrieve Consultant information.
     * @type {string}
     */
    @api recordId;

    /**
     * @description Defines the heading displayed on the summary card.
     * @type {string}
     * @default 'Consultant Summary'
     */
    @api title = 'Consultant Summary';

    /**
     * @description Controls whether the card header is displayed.
     * @type {boolean}
     * @default false
     */
    @api showHeader = false;

    /**
     * @description Defines the number of columns in the summary grid.
     *              The value is restricted to a minimum of 1
     *              and a maximum of 3.
     * @type {number}
     * @default 2
     */
    @api columns = 2;

    /**
     * @description Specifies the API name of the Consultant Field Set
     *              used to determine which fields are displayed.
     * @type {string}
     * @default 'Consultant_Summary'
     */
    @api fieldSetName = 'Consultant_Summary';

    /**
     * @description Stores the formatted Consultant field information
     *              returned by the Apex controller.
     * @type {Array<Object>}
     */
    fields = [];

    /**
     * @description Stores any error encountered while retrieving
     *              Consultant summary information.
     * @type {Object|string}
     */
    error;

    /**
     * @description Indicates whether Consultant summary information
     *              is currently being loaded.
     * @type {boolean}
     */
    isLoading = true;

    /**
     * @description Retrieves Consultant summary information from Apex
     *              whenever recordId or fieldSetName changes.
     *              Formats the returned fields for display and handles
     *              any errors encountered during retrieval.
     * @param {Object} result The wire result containing data or error.
     * @param {Object} result.data The Consultant summary response.
     * @param {Object} result.error The error returned by Apex.
     * @returns {void}
     * @see ConsultantSummaryController.getConsultantSummary
     * @see reduceError
     */
    @wire(getConsultantSummary, {
        recordId: '$recordId',
        fieldSetName: '$fieldSetName'
    })
    wiredConsultantSummary({ data, error }) {
        this.isLoading = false;

        if (data) {
            this.error = undefined;

            this.fields = data.fields.map(field => ({
                key: field.fieldName,
                label: field.label,
                value: field.value == null
                    ? '—'
                    : String(field.value)
            }));

        } else if (error) {
            this.fields = [];
            this.error = this.reduceError(error);
        }
    }

    /**
     * @description Calculates the CSS grid template based on the
     *              configured column count. Restricts the number
     *              of columns to a range of 1 to 3.
     * @returns {string} CSS grid-template-columns style declaration.
     */
    get gridStyle() {
        const columnCount = Math.min(
            3,
            Math.max(1, Number(this.columns) || 2)
        );

        return `grid-template-columns: repeat(${columnCount}, minmax(0, 1fr));`;
    }

    /**
     * @description Checks whether Consultant summary fields are available
     *              for rendering.
     * @returns {boolean} True if at least one field is available;
     *                    otherwise, false.
     */
    get hasFields() {
        return this.fields.length > 0;
    }

    /**
     * @description Extracts a readable error message from Salesforce
     *              errors returned by Apex or the Lightning framework.
     *              Handles both array-based and single error responses.
     * @param {Object} error The error object returned by the wire service.
     * @returns {string} A readable error message.
     */
    reduceError(error) {
        if (Array.isArray(error.body)) {
            return error.body.map(e => e.message).join(', ');
        }

        return error.body?.message ||
            error.message ||
            'Something went wrong while loading Consultant data.';
    }
}
