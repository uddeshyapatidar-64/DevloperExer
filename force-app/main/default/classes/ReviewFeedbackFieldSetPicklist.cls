/**
 * @author Uddeshya Patidar
 * @Date 2026-12-09
 * @group Timeline
 * @description App Builder picklist provider for Review_Feedback__c Field Sets.
 * @see AchievementTimelineController
 */
global with sharing class ReviewFeedbackFieldSetPicklist extends VisualEditor.DynamicPickList {

    global override VisualEditor.DataRow getDefaultValue() {
        return new VisualEditor.DataRow('Select a Field Set', '');
    }

    /**
     * @description Returns all Review_Feedback__c Field Sets for App Builder.
     * @return VisualEditor.DynamicPickListRows Sorted Review_Feedback__c Field Set options.
     */
    global override VisualEditor.DynamicPickListRows getValues() {
        return FieldSetPicklistUtil.buildRows(
            Schema.SObjectType.Review_Feedback__c.FieldSets.getMap(),
            getDefaultValue()
        );
    }

    global override Boolean isValid(Object attributeValue) {
        return true;
    }
}
