/**
 * @author Uddeshya Patidar
 * @date 2026-12-07
 * @group General
 * @description Provides a dynamic picklist of Consultant field sets
 *              for selection in Lightning App Builder.
 *              Defaults to the Consultant_Summary field set when available.
 * @see ConsultantSummaryController
 */
global class ConsultantFieldSetPicklist extends VisualEditor.DynamicPickList {

    /**
     * @description Returns the default field set for the Consultant object.
     *              Prioritizes Consultant_Summary. If it does not exist,
     *              returns the first field set in alphabetical order.
     * @return VisualEditor.DataRow containing the default field set label
     *         and API name, or null if no field sets exist.
     * @see getValues
     */
    global override VisualEditor.DataRow getDefaultValue() {

        Map<String, Schema.FieldSet> fieldSets =
            Schema.SObjectType.Consultant__c.FieldSets.getMap();

        if (fieldSets.containsKey('Consultant_Summary')) {

            Schema.FieldSet defaultFieldSet =
                fieldSets.get('Consultant_Summary');

            return new VisualEditor.DataRow(
                defaultFieldSet.getLabel(),
                defaultFieldSet.getName()
            );
        }

        List<String> fieldSetNames =
            new List<String>(fieldSets.keySet());

        fieldSetNames.sort();

        if (!fieldSetNames.isEmpty()) {

            Schema.FieldSet firstFieldSet =
                fieldSets.get(fieldSetNames[0]);

            return new VisualEditor.DataRow(
                firstFieldSet.getLabel(),
                firstFieldSet.getName()
            );
        }

        return null;
    }

    /**
     * @description Retrieves all available field sets from the Consultant
     *              object and converts them into dynamic picklist rows.
     *              The options are sorted alphabetically by field set API name.
     * @return VisualEditor.DynamicPickListRows containing all available
     *         Consultant field set options.
     * @see getDefaultValue
     */
    global override VisualEditor.DynamicPickListRows getValues() {

        VisualEditor.DynamicPickListRows rows =
            new VisualEditor.DynamicPickListRows();

        Map<String, Schema.FieldSet> fieldSets =
            Schema.SObjectType.Consultant__c.FieldSets.getMap();

        List<String> fieldSetNames =
            new List<String>(fieldSets.keySet());

        fieldSetNames.sort();

        for (String fieldSetName : fieldSetNames) {

            Schema.FieldSet currentFieldSet =
                fieldSets.get(fieldSetName);

            VisualEditor.DataRow option =
                new VisualEditor.DataRow(
                    currentFieldSet.getLabel(),
                    currentFieldSet.getName()
                );

            rows.addRow(option);
        }

        return rows;
    }
}
