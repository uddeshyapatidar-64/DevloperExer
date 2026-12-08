/**
 * @author Uddeshya Patidar
 * @date 2026-12-06
 * @group General
 * @description Provides server-side functionality for the Consultant Summary
 *              Lightning Web Component. Retrieves Consultant field values
 *              dynamically using a selected Field Set and supports records
 *              opened from both Consultant and Talent Review objects.
 * @see ConsultantFieldSetPicklist
 */
public with sharing class ConsultantSummaryController {

    /**
     * @description Represents an individual field displayed in the
     *              Consultant Summary component.
     */
    public class SummaryField {

        @AuraEnabled
        public String label { get; set; }

        @AuraEnabled
        public String fieldName { get; set; }

        @AuraEnabled
        public String fieldType { get; set; }

        @AuraEnabled
        public Object value { get; set; }
    }

    /**
     * @description Represents the complete Consultant Summary response,
     *              including the Consultant record ID and its selected fields.
     */
    public class SummaryData {

        @AuraEnabled
        public Id consultantId { get; set; }

        @AuraEnabled
        public List<SummaryField> fields { get; set; }

        /**
         * @description Initializes the fields collection to an empty list.
         */
        public SummaryData() {
            fields = new List<SummaryField>();
        }
    }

    /**
     * @description Retrieves Consultant information dynamically based on
     *              the selected Field Set. Supports Consultant and
     *              Talent Review record IDs. Checks object and field
     *              accessibility before retrieving data.
     * @param recordId The ID of the Consultant or Talent Review record.
     * @param fieldSetName The API name of the Consultant Field Set
     *                     used to determine which fields to retrieve.
     * @return SummaryData containing the Consultant ID and accessible
     *         field information, including labels, API names, types and values.
     * @throws AuraHandledException If the record ID is missing, the record
     *         type is unsupported, required permissions are missing,
     *         or the selected Field Set does not exist.
     * @example
     * SummaryData result = ConsultantSummaryController.getConsultantSummary(
     *     consultantRecordId,
     *     'Consultant_Summary'
     * );
     * @see SummaryField
     * @see SummaryData
     * @see ConsultantFieldSetPicklist
     */
    @AuraEnabled(cacheable=true)
    public static SummaryData getConsultantSummary(
        Id recordId,
        String fieldSetName
    ) {

        if (recordId == null) {
            throw new AuraHandledException('Record ID is required.');
        }

        Schema.SObjectType currentObject = recordId.getSObjectType();
        Id consultantId;

        if (currentObject == Consultant__c.SObjectType) {
            consultantId = recordId;
        }
        else if (currentObject == Talent_Review__c.SObjectType) {

            Schema.DescribeSObjectResult reviewDescribe =
                Talent_Review__c.SObjectType.getDescribe();

            Schema.DescribeFieldResult lookupDescribe =
                Talent_Review__c.Consultant__c.getDescribe();

            if (!reviewDescribe.isAccessible() ||
                !lookupDescribe.isAccessible()) {

                throw new AuraHandledException(
                    'You do not have permission to access the Talent Review relationship.'
                );
            }

            List<Talent_Review__c> reviews = [
                SELECT Consultant__c
                FROM Talent_Review__c
                WHERE Id = :recordId
                LIMIT 1
            ];

            if (reviews.isEmpty() || reviews[0].Consultant__c == null) {
                return new SummaryData();
            }

            consultantId = reviews[0].Consultant__c;
        }
        else {
            throw new AuraHandledException(
                'This component supports Consultant and Talent Review records only.'
            );
        }

        if (!Consultant__c.SObjectType.getDescribe().isAccessible()) {
            throw new AuraHandledException(
                'You do not have permission to access Consultants.'
            );
        }

        if (String.isBlank(fieldSetName)) {
            fieldSetName = 'Consultant_Summary';
        }

        Schema.FieldSet fieldSet =
            Schema.SObjectType.Consultant__c.FieldSets
                .getMap()
                .get(fieldSetName);

        if (fieldSet == null) {
            throw new AuraHandledException(
                'The selected Field Set does not exist.'
            );
        }

        List<String> selectedFields = new List<String>{ 'Id' };

        List<SummaryField> summaryFields =
            new List<SummaryField>();

        Map<String, Schema.SObjectField> fieldMap =
            Consultant__c.SObjectType.getDescribe()
                .fields.getMap();

        for (Schema.FieldSetMember member : fieldSet.getFields()) {

            String fieldPath = member.getFieldPath();

            if (fieldPath.contains('.')) {
                continue;
            }

            if (!fieldMap.containsKey(fieldPath)) {
                continue;
            }

            Schema.DescribeFieldResult fieldDescribe =
                fieldMap.get(fieldPath).getDescribe();

            if (!fieldDescribe.isAccessible()) {
                continue;
            }

            selectedFields.add(fieldPath);

            SummaryField item = new SummaryField();

            item.label = member.getLabel();
            item.fieldName = fieldPath;
            item.fieldType = String.valueOf(fieldDescribe.getType());

            summaryFields.add(item);
        }

        String query =
            'SELECT ' + String.join(selectedFields, ',') +
            ' FROM Consultant__c' +
            ' WHERE Id = :consultantId LIMIT 1';

        List<SObject> records = Database.query(query);

        if (records.isEmpty()) {
            return new SummaryData();
        }

        SObject consultant = Security.stripInaccessible(
            AccessType.READABLE,
            records
        ).getRecords()[0];

        SummaryData result = new SummaryData();

        result.consultantId = consultantId;

        for (SummaryField item : summaryFields) {

            item.value = consultant.get(item.fieldName);

            result.fields.add(item);
        }

        return result;
    }
}
