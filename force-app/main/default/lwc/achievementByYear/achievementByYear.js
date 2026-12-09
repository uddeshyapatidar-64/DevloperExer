import { LightningElement, api, wire } from 'lwc';

import getTimeline from
    '@salesforce/apex/AchievementTimelineController.getTimeline';

import { refreshApex } from '@salesforce/apex';

/**
 * Displays consultant Achievement__c or Review_Feedback__c records grouped by year.
 */
export default class AchievementTimeline extends LightningElement {
    @api recordId;
    @api title = 'Achievement Timeline';
    @api displayMode = 'Achievement';
    @api objectApiName = 'Achievement__c';
    @api targetObjectApiName = '';
    @api consultantFieldApiName = 'Consultant__c';
    @api dateFieldApiName = 'Date__c';
    @api recordTypeDeveloperName = '';
    @api headerFieldSetName = 'Achievement_Header';
    @api scoresFieldSetName = 'Achievement_Scores';
    @api detailsFieldSetName = 'Achievement_Details';
    @api feedbackFieldSetName = '';
    @api sortOrder = 'NEWEST';

    sections = [];
    activeSectionName;
    error;
    isLoading = true;
    wiredTimelineResult;

    @wire(getTimeline, {
        recordId: '$recordId',
        objectApiName: '$effectiveObjectApiName',
        consultantFieldApiName: '$consultantFieldApiName',
        dateFieldApiName: '$dateFieldApiName',
        recordTypeDeveloperName: '$recordTypeDeveloperName',
        headerFieldSetName: '$effectiveHeaderFieldSetName',
        scoresFieldSetName: '$effectiveScoresFieldSetName',
        detailsFieldSetName: '$effectiveDetailsFieldSetName',
        feedbackFieldSetName: '$effectiveFeedbackFieldSetName',
        sortOrder: '$sortOrder'
    })
    wiredTimeline(result) {

        this.wiredTimelineResult = result;

        const { data, error } = result;

        this.isLoading = false;

        if (data) {

            this.error = undefined;

            this.sections = data.map(group => ({
                name: group.yearLabel,
                label: `${group.yearLabel} (${group.count})`,
                achievements: group.records.map(record => ({
                    recordId: record.recordId,
                    name: record.name,
                    recordUrl: '/' + record.recordId,
                    headerFields: (record.headerFields || []).map(field => ({
                        ...field,
                        isName: field.fieldName === 'Name',
                        displayValue: field.value || '—'
                    })),
                    scoreFields: (record.scoreFields || []).map(field => ({
                        ...field,
                        displayValue: field.value || '—'
                    })),
                    detailFields: (record.detailFields || []).map(field => ({
                        ...field,
                        displayValue: field.value || '—'
                    })),
                    fields: (record.fields || []).map(field => ({
                        ...field,
                        isName: field.fieldName === 'Name',
                        isDate: field.dataType === 'DATE',
                        isDateTime: field.dataType === 'DATETIME',
                        hasValue: field.value !== '' && field.value !== null && field.value !== undefined,
                        displayValue: field.value || '—'
                    }))
                }))
            }));

            this.activeSectionName = this.sections.length
                ? this.sections[0].name
                : undefined;

        } else if (error) {

            this.sections = [];

            this.activeSectionName = undefined;

            this.error = this.reduceError(error);
        }
    }


    /**
     * Resolves the target SObject API name, falling back when Lightning Record Page
     * injects the host page's objectApiName (Consultant__c or Talent_Review__c).
     */
    get effectiveObjectApiName() {
        if (this.targetObjectApiName) {
            return this.targetObjectApiName;
        }
        if (
            this.objectApiName &&
            this.objectApiName !== 'Consultant__c' &&
            this.objectApiName !== 'Talent_Review__c'
        ) {
            return this.objectApiName;
        }
        return this.isFeedbackMode ? 'Review_Feedback__c' : 'Achievement__c';
    }

    get effectiveHeaderFieldSetName() {
        return this.isAchievementMode ? this.headerFieldSetName : '';
    }

    get effectiveScoresFieldSetName() {
        return this.isAchievementMode ? this.scoresFieldSetName : '';
    }

    get effectiveDetailsFieldSetName() {
        return this.isAchievementMode ? this.detailsFieldSetName : '';
    }

    get effectiveFeedbackFieldSetName() {
        return this.isFeedbackMode ? this.feedbackFieldSetName : '';
    }

    get isAchievementMode() {
        return this.displayMode === 'Achievement';
    }

    get isFeedbackMode() {
        return this.displayMode === 'Feedback';
    }

    get hasRecords() {
        return this.sections.length > 0;
    }

    get emptyMessage() {
        if (!this.isFeedbackMode) {
            return 'No achievements have been recorded for this Consultant yet.';
        }
        if (this.recordTypeDeveloperName === 'Self_Review') {
            return 'No Self Review records have been recorded for this Consultant yet.';
        }
        if (this.recordTypeDeveloperName === 'Employer_Feedback') {
            return 'No Employer Feedback records have been recorded for this Consultant yet.';
        }
        return 'No feedback records have been recorded for this Consultant yet.';
    }


    /**
     * Refreshes the wired timeline data from Apex.
     */
    async handleRefresh() {

        this.isLoading = true;

        try {

            await refreshApex(this.wiredTimelineResult);

        } catch (error) {

            this.error = this.reduceError(error);

        } finally {

            this.isLoading = false;
        }
    }


    /**
     * Extracts a user-friendly message from an Apex/LDS error object.
     */
    reduceError(error) {

        if (Array.isArray(error.body)) {
            return error.body.map(item => item.message).join(', ');
        }

        return error.body?.message ||
            error.message ||
            'Unable to load timeline information.';
    }
}
