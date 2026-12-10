/**
 * @author Uddeshya Patidar
 * @Date 2026-12-09
 * @group Timeline
 * @description App Builder picklist provider for Achievement__c Field Sets.
 * @see AchievementTimelineController
 */
global with sharing class AchievementFieldSetPicklist extends VisualEditor.DynamicPickList {

    global override VisualEditor.DataRow getDefaultValue() {
        return new VisualEditor.DataRow('Select a Field Set', '');
    }

    /**
     * @description Returns all Achievement__c Field Sets for App Builder.
     * @return VisualEditor.DynamicPickListRows Sorted Achievement__c Field Set options.
     */
    global override VisualEditor.DynamicPickListRows getValues() {
        return FieldSetPicklistUtil.buildRows(
            Schema.SObjectType.Achievement__c.FieldSets.getMap(),
            getDefaultValue()
        );
    }

    global override Boolean isValid(Object attributeValue) {
        return true;
    }
}
