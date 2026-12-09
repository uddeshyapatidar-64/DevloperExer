/**
 * @author Uddeshya Patidar
 * @Date 2026-12-09
 * @group Timeline
 * @description Dynamic picklist provider that supplies Review_Feedback__c field sets to Lightning App Builder.
 * @see AchievementTimelineController
 */
global with sharing class ReviewFeedbackFieldSetPicklist
    extends VisualEditor.DynamicPickList {

    /**
     * @description Returns the default placeholder option for the App Builder picklist.
     * @return VisualEditor.DataRow Default "Select a Field Set" row with an empty value.
     */
    global override VisualEditor.DataRow getDefaultValue() {
        return new VisualEditor.DataRow(
            'Select a Field Set',
            ''
        );
    }

    /**
     * @description Retrieves all field sets defined on Review_Feedback__c sorted by API name.
     * @return VisualEditor.DynamicPickListRows Available field set options for App Builder.
     */
    global override VisualEditor.DynamicPickListRows getValues() {
        VisualEditor.DynamicPickListRows options =
            new VisualEditor.DynamicPickListRows();

        Map<String, Schema.FieldSet> fieldSets =
            Schema.SObjectType.Review_Feedback__c.FieldSets.getMap();

        List<String> fieldSetNames = new List<String>(fieldSets.keySet());
        fieldSetNames.sort();

        for (String fieldSetName : fieldSetNames) {
            Schema.FieldSet fieldSet = fieldSets.get(fieldSetName);
            options.addRow(
                new VisualEditor.DataRow(
                    fieldSet.getLabel(),
                    fieldSetName
                )
            );
        }

        return options;
    }

    /**
     * @description Validates the selected picklist attribute value without re-querying all field sets.
     * @param attributeValue The selected field set API name.
     * @return Boolean Always returns true.
     */
    global override Boolean isValid(Object attributeValue) {
        return true;
    }
}
