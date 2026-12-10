/**
 * @author Uddeshya Patidar
 * @Date 2026-12-09
 * @group General
 * @description Server-side controller for the consultantSummary LWC. Resolves a Consultant
 *              from a Consultant__c or Talent_Review__c record and loads Field Set fields.
 * @see ConsultantFieldSetPicklist
 */
public with sharing class ConsultantSummaryController {

    public class SummaryField {
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String fieldName { get; set; }
        @AuraEnabled public String fieldType { get; set; }
        @AuraEnabled public Object value { get; set; }
    }

    public class SummaryData {
        @AuraEnabled public Id consultantId { get; set; }
        @AuraEnabled public List<SummaryField> fields { get; set; }

        public SummaryData() {
            fields = new List<SummaryField>();
        }
    }

    /**
     * @description Resolves the Consultant__c ID from a Consultant__c or Talent_Review__c record ID.
     * @param recordId Current record page ID.
     * @return Id Resolved Consultant__c ID, or null if absent.
     * @throws AuraHandledException When recordId belongs to an unsupported SObject.
     */
    public static Id resolveConsultantId(Id recordId) {
        if (recordId == null) {
            return null;
        }
        Schema.SObjectType sType = recordId.getSObjectType();
        if (sType == Consultant__c.SObjectType) {
            return recordId;
        }
        if (sType == Talent_Review__c.SObjectType) {
            List<Talent_Review__c> reviews = [
                SELECT Consultant__c
                FROM Talent_Review__c
                WHERE Id = :recordId
                WITH USER_MODE
                LIMIT 1
            ];
            return reviews.isEmpty() ? null : reviews[0].Consultant__c;
        }
        throw new AuraHandledException('Only Consultant and Talent Review records are supported.');
    }

    /**
     * @description Retrieves read-only Consultant__c fields defined in the selected Field Set.
     * @param recordId Record ID of the Consultant__c or Talent_Review__c page.
     * @param fieldSetName API name of the Consultant__c Field Set (defaults to Consultant_Summary).
     * @return SummaryData Consultant ID and Field Set field values.
     * @throws AuraHandledException When the Field Set does not exist or record type is unsupported.
     */
    @AuraEnabled(cacheable=true)
    public static SummaryData getConsultantSummary(Id recordId, String fieldSetName) {
        Id consultantId = resolveConsultantId(recordId);
        if (consultantId == null) {
            return new SummaryData();
        }

        String fsName = String.isBlank(fieldSetName) ? 'Consultant_Summary' : fieldSetName;
        Schema.FieldSet fs = Schema.SObjectType.Consultant__c.FieldSets.getMap().get(fsName);
        if (fs == null) {
            throw new AuraHandledException('Field Set not found: ' + fsName);
        }

        List<String> selectFields = new List<String>{ 'Id' };
        List<SummaryField> summaryFields = new List<SummaryField>();

        for (Schema.FieldSetMember member : fs.getFields()) {
            String path = member.getFieldPath();
            Schema.DescribeFieldResult d = member.getSObjectField().getDescribe();
            if (path.contains('.') || !d.isAccessible()) {
                continue;
            }
            selectFields.add(path);
            SummaryField item = new SummaryField();
            item.label = member.getLabel();
            item.fieldName = path;
            item.fieldType = String.valueOf(d.getType());
            summaryFields.add(item);
        }

        String query = 'SELECT ' + String.join(selectFields, ', ') +
            ' FROM Consultant__c WHERE Id = :consultantId LIMIT 1';
        List<SObject> records = Database.query(query, AccessLevel.USER_MODE);
        if (records.isEmpty()) {
            return new SummaryData();
        }

        SummaryData result = new SummaryData();
        result.consultantId = consultantId;
        for (SummaryField item : summaryFields) {
            item.value = records[0].get(item.fieldName);
            result.fields.add(item);
        }
        return result;
    }
}
