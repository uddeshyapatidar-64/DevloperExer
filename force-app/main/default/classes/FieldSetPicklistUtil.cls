/**
 * @author Uddeshya Patidar
 * @Date 2026-12-09
 * @group Timeline
 * @description Shared helper that builds App Builder picklist rows from an SObject FieldSet map.
 */
public with sharing class FieldSetPicklistUtil {

    /**
     * @description Converts a FieldSet map into sorted VisualEditor.DynamicPickListRows.
     * @param fieldSets Map of FieldSet API names to Schema.FieldSet instances.
     * @param defaultRow Optional default row added at the top of the picklist.
     * @return VisualEditor.DynamicPickListRows Sorted picklist rows.
     */
    public static VisualEditor.DynamicPickListRows buildRows(
        Map<String, Schema.FieldSet> fieldSets,
        VisualEditor.DataRow defaultRow
    ) {
        VisualEditor.DynamicPickListRows rows = new VisualEditor.DynamicPickListRows();
        if (defaultRow != null) {
            rows.addRow(defaultRow);
        }
        List<String> names = new List<String>(fieldSets.keySet());
        names.sort();
        for (String name : names) {
            Schema.FieldSet fs = fieldSets.get(name);
            rows.addRow(new VisualEditor.DataRow(fs.getLabel(), fs.getName()));
        }
        return rows;
    }
}
