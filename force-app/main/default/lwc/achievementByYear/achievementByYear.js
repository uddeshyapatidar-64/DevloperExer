import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { subscribe, unsubscribe, publish, MessageContext, APPLICATION_SCOPE } from 'lightning/messageService';
import getTimeline from '@salesforce/apex/AchievementTimelineController.getTimeline';
import TIMELINE_REFRESH_CHANNEL from '@salesforce/messageChannel/TimelineRefresh__c';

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
    @api feedbackHeaderFieldSetName = '';
    @api feedbackFieldSetName = '';
    @api sortOrder = 'NEWEST';

    @api showYearAverages = false;
    @api showRatingRow = false;
    @api showAchievementCount = false;
    @api showNewAchievementButton = false;

    sections = [];
    activeSectionName;
    error;
    isLoading = true;
    wiredTimelineResult;

    isNewAchievementModalOpen = false;
    isSavingAchievement = false;
    modalConsultantId;
    modalFeedbackId;

    subscription = null;
    instanceId = `${Date.now()}-${Math.random()}`;

    @wire(MessageContext) messageContext;

    connectedCallback() {
        if (!this.subscription && this.messageContext) {
            this.subscription = subscribe(
                this.messageContext,
                TIMELINE_REFRESH_CHANNEL,
                msg => {
                    if (msg?.sourceInstanceId !== this.instanceId) {
                        this.handleRefresh();
                    }
                },
                { scope: APPLICATION_SCOPE }
            );
        }
    }

    disconnectedCallback() {
        if (this.subscription) {
            unsubscribe(this.subscription);
            this.subscription = null;
        }
    }

    /**
     * Loads timeline records from Apex whenever configuration or recordId changes.
     */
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
        sortOrder: '$sortOrder',
        includeFeedbackExtras: '$includeFeedbackExtras'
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
                yearAverages: [
                    { key: 'tech', label: 'Technical Skill', value: this.fmt(group.avgTechnicalSkill) },
                    { key: 'comm', label: 'Communication', value: this.fmt(group.avgCommunication) },
                    { key: 'team', label: 'Teamwork', value: this.fmt(group.avgTeamwork) },
                    { key: 'impact', label: 'Client Impact', value: this.fmt(group.avgClientImpact) },
                    { key: 'overall', label: 'Overall Rating', value: this.fmt(group.avgOverall) }
                ],
                records: group.records.map(rec => ({
                    recordId: rec.recordId,
                    consultantId: rec.consultantId,
                    recordUrl: '/' + rec.recordId,
                    achievementCount: rec.achievementCount ?? 0,
                    ratings: [
                        { key: 'tech', label: 'Technical Skill', value: this.fmt(rec.technicalSkillRating) },
                        { key: 'comm', label: 'Communication', value: this.fmt(rec.communicationRating) },
                        { key: 'team', label: 'Teamwork', value: this.fmt(rec.teamworkRating) },
                        { key: 'impact', label: 'Client Impact', value: this.fmt(rec.clientImpactRating) }
                    ],
                    headerFields: this.mapFields(rec.headerFields),
                    scoreFields: this.mapFields(rec.scoreFields),
                    detailFields: this.mapFields(rec.detailFields),
                    fields: this.mapFields(rec.fields)
                }))
            }));
            this.activeSectionName = this.sections.length ? this.sections[0].name : undefined;
        } else if (error) {
            this.sections = [];
            this.activeSectionName = undefined;
            this.error = this.reduceError(error);
        }
    }

    mapFields(fields) {
        return (fields || []).map(f => {
            const hasVal = f.value !== '' && f.value !== null && f.value !== undefined;
            const isUrl = f.fieldName === 'Name' && hasVal;
            const isDate = !isUrl && f.dataType === 'DATE' && hasVal;
            const isDateTime = !isUrl && f.dataType === 'DATETIME' && hasVal;
            return {
                ...f,
                isUrl,
                isDate,
                isDateTime,
                isPlainText: !isUrl && !isDate && !isDateTime,
                displayValue: f.value || '—'
            };
        });
    }

    fmt(val) {
        return val !== null && val !== undefined ? String(val) : '—';
    }

    get effectiveObjectApiName() {
        if (this.targetObjectApiName) {
            return this.targetObjectApiName;
        }
        if (this.objectApiName && this.objectApiName !== 'Consultant__c' && this.objectApiName !== 'Talent_Review__c') {
            return this.objectApiName;
        }
        return this.isFeedbackMode ? 'Review_Feedback__c' : 'Achievement__c';
    }

    get effectiveHeaderFieldSetName() {
        return this.isAchievementMode ? this.headerFieldSetName : this.feedbackHeaderFieldSetName;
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

    get includeFeedbackExtras() {
        return this.isFeedbackMode && (this.showYearAverages || this.showRatingRow || this.showAchievementCount);
    }

    get showSectionAverages() {
        return this.isFeedbackMode && this.showYearAverages;
    }

    get hasFeedbackHeaderOrActions() {
        return Boolean(this.feedbackHeaderFieldSetName) || this.showAchievementCount || this.showNewAchievementButton;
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
     * Opens the New Achievement modal prefilled with the Consultant and Feedback IDs.
     */
    handleOpenNewAchievement(event) {
        this.modalFeedbackId = event.currentTarget.dataset.feedbackId;
        this.modalConsultantId = event.currentTarget.dataset.consultantId;
        this.isNewAchievementModalOpen = true;
    }

    handleCloseNewAchievement() {
        this.isNewAchievementModalOpen = false;
        this.isSavingAchievement = false;
        this.modalFeedbackId = undefined;
        this.modalConsultantId = undefined;
    }

    handleAchievementSubmit() {
        this.isSavingAchievement = true;
    }

    /**
     * Refreshes this timeline and notifies sibling timelines after creating an Achievement.
     */
    async handleAchievementSuccess() {
        this.handleCloseNewAchievement();
        this.dispatchEvent(new ShowToastEvent({
            title: 'Success',
            message: 'Achievement created successfully.',
            variant: 'success'
        }));
        await this.handleRefresh();
        if (this.messageContext) {
            publish(this.messageContext, TIMELINE_REFRESH_CHANNEL, { sourceInstanceId: this.instanceId });
        }
    }

    handleAchievementError() {
        this.isSavingAchievement = false;
    }

    /**
     * Reloads timeline data from Apex.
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

    reduceError(error) {
        if (Array.isArray(error.body)) {
            return error.body.map(e => e.message).join(', ');
        }
        return error.body?.message || error.message || 'Unable to load timeline information.';
    }
}
