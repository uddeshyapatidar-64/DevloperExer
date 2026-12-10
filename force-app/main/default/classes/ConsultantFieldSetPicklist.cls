/**
 * @author Uddeshya Patidar
 * @Date 2026-12-09
 * @group General
 * @description App Builder picklist provider for Consultant__c Field Sets.
 * @see ConsultantSummaryController
 */
global class ConsultantFieldSetPicklist extends VisualEditor.DynamicPickList {

    global override VisualEditor.DataRow getDefaultValue() {
        Map<String, Schema.FieldSet> fieldSets = Schema.SObjectType.Consultant__c.FieldSets.getMap();
        if (fieldSets.containsKey('Consultant_Summary')) {
            Schema.FieldSet fs = fieldSets.get('Consultant_Summary');
            return new VisualEditor.DataRow(fs.getLabel(), fs.getName());
        }
        List<String> names = new List<String>(fieldSets.keySet());
        names.sort();
        if (!names.isEmpty()) {
            Schema.FieldSet fs = fieldSets.get(names[0]);
            return new VisualEditor.DataRow(fs.getLabel(), fs.getName());
        }
        return null;
    }

    /**
     * @description Returns all Consultant__c Field Sets for App Builder.
     * @return VisualEditor.DynamicPickListRows Sorted Consultant__c Field Set options.
     */
    global override VisualEditor.DynamicPickListRows getValues() {
        return FieldSetPicklistUtil.buildRows(
            Schema.SObjectType.Consultant__c.FieldSets.getMap(),
            null
        );
    }
}
