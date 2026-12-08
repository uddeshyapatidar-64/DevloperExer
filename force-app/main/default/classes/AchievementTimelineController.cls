/**
 * @author Uddeshya Patidar
 * @Date 2026-12-08
 * @group Timeline
 * @description Generic Apex controller for the achievementByYear LWC. Queries consultant-related
 *              records (such as Achievement__c or Review_Feedback__c), resolves configured Field Sets,
 *              and groups the records by year.
 * @see AchievementFieldSetPicklist
 */
public with sharing class AchievementTimelineController {

    /**
     * @description Represents a single rendered field from a configured Field Set.
     */
    public class TimelineField {
        @AuraEnabled
        public String label { get; set; }

        @AuraEnabled
        public String fieldName { get; set; }

        @AuraEnabled
        public String value { get; set; }

        @AuraEnabled
        public String helpText { get; set; }

        @AuraEnabled
        public String dataType { get; set; }
    }

    /**
     * @description Represents a single record card within a year group.
     */
    public class TimelineRecord {
        @AuraEnabled
        public Id recordId { get; set; }

        @AuraEnabled
        public String name { get; set; }

        @AuraEnabled
        public List<TimelineField> headerFields { get; set; }

        @AuraEnabled
        public List<TimelineField> scoreFields { get; set; }

        @AuraEnabled
        public List<TimelineField> detailFields { get; set; }

        @AuraEnabled
        public List<TimelineField> fields { get; set; }
    }

    /**
     * @description Represents a year accordion section containing matching records.
     */
    public class TimelineYearGroup {
        @AuraEnabled
        public String yearLabel { get; set; }

        @AuraEnabled
        public Integer count { get; set; }

        @AuraEnabled
        public List<TimelineRecord> records { get; set; }
    }

    private class FieldInfo {
        String label;
        String fieldName;
        String relationshipName;
        String helpText;
        Schema.DisplayType dataType;

        FieldInfo(
            String label,
            String fieldName,
            String relationshipName,
            String helpText,
            Schema.DisplayType dataType
        ) {
            this.label = label;
            this.fieldName = fieldName;
            this.relationshipName = relationshipName;
            this.helpText = helpText;
            this.dataType = dataType;
        }
    }

    /**
     * @description Retrieves timeline records for a Consultant or Talent Review, grouped by year.
     * @param recordId Record ID of the current Consultant__c or Talent_Review__c page.
     * @param objectApiName API name of the target SObject to query (e.g., Achievement__c, Review_Feedback__c).
     * @param consultantFieldApiName API name of the lookup/master-detail field referencing Consultant__c.
     * @param dateFieldApiName API name of the Date or DateTime field used to group records by year.
     * @param recordTypeDeveloperName Optional RecordType DeveloperName filter.
     * @param headerFieldSetName Optional Field Set API name for the Achievement header area.
     * @param scoresFieldSetName Optional Field Set API name for the Achievement scores area.
     * @param detailsFieldSetName Optional Field Set API name for the Achievement details area.
     * @param feedbackFieldSetName Optional Field Set API name for the Feedback card layout.
     * @param sortOrder Year sort direction ('NEWEST' or 'OLDEST').
     * @return List<TimelineYearGroup> Year-grouped timeline records in the requested sort order.
     * @throws AuraHandledException When inputs, object/field permissions, or configured Field Sets are invalid.
     * @example
     * List<AchievementTimelineController.TimelineYearGroup> groups =
     *     AchievementTimelineController.getTimeline(
     *         consultantId, 'Review_Feedback__c', 'Consultant__c', 'Date__c',
     *         'Self_Review', null, null, null, 'Self_Review_Fields', 'NEWEST'
     *     );
     */
    @AuraEnabled(cacheable=true)
    public static List<TimelineYearGroup> getTimeline(
        Id recordId,
        String objectApiName,
        String consultantFieldApiName,
        String dateFieldApiName,
        String recordTypeDeveloperName,
        String headerFieldSetName,
        String scoresFieldSetName,
        String detailsFieldSetName,
        String feedbackFieldSetName,
        String sortOrder
    ) {
        if (recordId == null) {
            throw new AuraHandledException('A record ID is required.');
        }

        Id consultantId = resolveConsultantId(recordId);
        if (consultantId == null) {
            return new List<TimelineYearGroup>();
        }

        if (String.isBlank(objectApiName)) {
            throw new AuraHandledException('An object API name is required.');
        }

        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();
        if (!globalDescribe.containsKey(objectApiName)) {
            throw new AuraHandledException('The configured object does not exist.');
        }

        Schema.DescribeSObjectResult objectDescribe =
            globalDescribe.get(objectApiName).getDescribe();

        if (!objectDescribe.isAccessible()) {
            throw new AuraHandledException(
                'You do not have permission to access this object.'
            );
        }

        Map<String, Schema.SObjectField> objectFields = objectDescribe.fields.getMap();

        if (
            String.isBlank(consultantFieldApiName) ||
            !objectFields.containsKey(consultantFieldApiName)
        ) {
            throw new AuraHandledException(
                'The configured Consultant lookup field does not exist.'
            );
        }

        Schema.DescribeFieldResult consultantFieldDescribe =
            objectFields.get(consultantFieldApiName).getDescribe();

        if (
            !consultantFieldDescribe.isAccessible() ||
            consultantFieldDescribe.getType() != Schema.DisplayType.Reference
        ) {
            throw new AuraHandledException(
                'The configured Consultant field must be an accessible lookup field.'
            );
        }

        Boolean referencesConsultant = false;
        for (Schema.SObjectType referenceType : consultantFieldDescribe.getReferenceTo()) {
            if (referenceType == Consultant__c.SObjectType) {
                referencesConsultant = true;
                break;
            }
        }

        if (!referencesConsultant) {
            throw new AuraHandledException(
                'The configured lookup field must reference Consultant.'
            );
        }

        if (
            String.isBlank(dateFieldApiName) ||
            !objectFields.containsKey(dateFieldApiName)
        ) {
            throw new AuraHandledException('The configured date field does not exist.');
        }

        Schema.DescribeFieldResult dateDescribe =
            objectFields.get(dateFieldApiName).getDescribe();

        if (
            !dateDescribe.isAccessible() ||
            (
                dateDescribe.getType() != Schema.DisplayType.Date &&
                dateDescribe.getType() != Schema.DisplayType.DateTime
            )
        ) {
            throw new AuraHandledException(
                'The configured date field must be an accessible Date or DateTime field.'
            );
        }

        Map<String, List<FieldInfo>> fieldSetGroups = new Map<String, List<FieldInfo>>{
            'header' => getFieldSetFields(objectDescribe, headerFieldSetName),
            'scores' => getFieldSetFields(objectDescribe, scoresFieldSetName),
            'details' => getFieldSetFields(objectDescribe, detailsFieldSetName),
            'feedback' => getFieldSetFields(objectDescribe, feedbackFieldSetName)
        };

        Set<String> selectedFields = new Set<String>{
            'Id',
            consultantFieldApiName,
            dateFieldApiName
        };

        Boolean hasNameField = objectFields.containsKey('Name');
        if (hasNameField) {
            selectedFields.add('Name');
        }

        for (List<FieldInfo> fields : fieldSetGroups.values()) {
            addFieldNames(selectedFields, fields);
        }

        List<String> fieldList = new List<String>(selectedFields);
        fieldList.sort();

        String query =
            'SELECT ' + String.join(fieldList, ', ') +
            ' FROM ' + objectApiName +
            ' WHERE ' + consultantFieldApiName + ' = :consultantId';

        if (!String.isBlank(recordTypeDeveloperName)) {
            if (!objectFields.containsKey('RecordTypeId')) {
                throw new AuraHandledException(
                    'Record types are not configured for ' + objectApiName + '.'
                );
            }
            query += ' AND RecordType.DeveloperName = :recordTypeDeveloperName';
        }

        String orderDirection =
            sortOrder != null && sortOrder.equalsIgnoreCase('OLDEST')
                ? 'ASC'
                : 'DESC';

        query += ' ORDER BY ' + dateFieldApiName + ' ' + orderDirection;

        List<SObject> records = Database.query(query, AccessLevel.USER_MODE);

        Map<Integer, TimelineYearGroup> groupsByYear = new Map<Integer, TimelineYearGroup>();
        List<Integer> years = new List<Integer>();
        TimelineYearGroup undatedGroup;

        for (SObject record : records) {
            Object dateValue = record.get(dateFieldApiName);
            Integer yearValue;

            if (dateValue != null) {
                yearValue = dateDescribe.getType() == Schema.DisplayType.Date
                    ? ((Date) dateValue).year()
                    : ((Datetime) dateValue).year();
            }

            String yearLabel = yearValue == null ? 'Undated' : String.valueOf(yearValue);
            TimelineYearGroup yearGroup;

            if (yearValue == null) {
                if (undatedGroup == null) {
                    undatedGroup = createYearGroup(yearLabel);
                }
                yearGroup = undatedGroup;
            } else {
                if (!groupsByYear.containsKey(yearValue)) {
                    yearGroup = createYearGroup(yearLabel);
                    groupsByYear.put(yearValue, yearGroup);
                    years.add(yearValue);
                } else {
                    yearGroup = groupsByYear.get(yearValue);
                }
            }

            TimelineRecord timelineRecord = new TimelineRecord();
            timelineRecord.recordId = (Id) record.get('Id');
            timelineRecord.name = hasNameField ? String.valueOf(record.get('Name')) : '';
            timelineRecord.headerFields = buildFields(record, fieldSetGroups.get('header'));
            timelineRecord.scoreFields = buildFields(record, fieldSetGroups.get('scores'));
            timelineRecord.detailFields = buildFields(record, fieldSetGroups.get('details'));
            timelineRecord.fields = buildFields(record, fieldSetGroups.get('feedback'));

            yearGroup.records.add(timelineRecord);
            yearGroup.count++;
        }

        years.sort();
        List<TimelineYearGroup> result = new List<TimelineYearGroup>();

        if (orderDirection == 'DESC') {
            for (Integer i = years.size() - 1; i >= 0; i--) {
                result.add(groupsByYear.get(years[i]));
            }
        } else {
            for (Integer yearValue : years) {
                result.add(groupsByYear.get(yearValue));
            }
        }

        if (undatedGroup != null) {
            result.add(undatedGroup);
        }

        return result;
    }

    /**
     * @description Initializes an empty TimelineYearGroup for the given year label.
     * @param yearLabel Display label for the year group (e.g., '2026' or 'Undated').
     * @return TimelineYearGroup Initialized year group instance.
     */
    private static TimelineYearGroup createYearGroup(String yearLabel) {
        TimelineYearGroup yearGroup = new TimelineYearGroup();
        yearGroup.yearLabel = yearLabel;
        yearGroup.count = 0;
        yearGroup.records = new List<TimelineRecord>();
        return yearGroup;
    }

    /**
     * @description Resolves the Consultant__c ID from either a Consultant__c or Talent_Review__c record ID.
     * @param recordId Record ID from the Lightning Record Page.
     * @return Id Resolved Consultant__c record ID, or null if not found.
     * @throws AuraHandledException When recordId belongs to an unsupported SObject type.
     */
    private static Id resolveConsultantId(Id recordId) {
        Schema.SObjectType objectType = recordId.getSObjectType();

        if (objectType == Consultant__c.SObjectType) {
            List<Consultant__c> consultants = [
                SELECT Id
                FROM Consultant__c
                WHERE Id = :recordId
                WITH USER_MODE
                LIMIT 1
            ];
            return consultants.isEmpty() ? null : consultants[0].Id;
        }

        if (objectType == Talent_Review__c.SObjectType) {
            List<Talent_Review__c> reviews = [
                SELECT Consultant__c
                FROM Talent_Review__c
                WHERE Id = :recordId
                WITH USER_MODE
                LIMIT 1
            ];
            return reviews.isEmpty() ? null : reviews[0].Consultant__c;
        }

        throw new AuraHandledException(
            'This component only supports Consultant and Talent Review records.'
        );
    }

    /**
     * @description Reads accessible direct fields from a configured Field Set on the target object.
     * @param objectDescribe Describe result of the target SObject.
     * @param fieldSetName API name of the Field Set to resolve.
     * @return List<FieldInfo> Accessible field metadata entries from the Field Set.
     * @throws AuraHandledException When a non-blank Field Set name does not exist on the object.
     */
    private static List<FieldInfo> getFieldSetFields(
        Schema.DescribeSObjectResult objectDescribe,
        String fieldSetName
    ) {
        if (String.isBlank(fieldSetName)) {
            return new List<FieldInfo>();
        }

        Map<String, Schema.FieldSet> fieldSets = objectDescribe.fieldSets.getMap();
        if (!fieldSets.containsKey(fieldSetName)) {
            throw new AuraHandledException('Field Set not found: ' + fieldSetName);
        }

        Map<String, Schema.SObjectField> objectFields = objectDescribe.fields.getMap();
        List<FieldInfo> result = new List<FieldInfo>();

        for (Schema.FieldSetMember member : fieldSets.get(fieldSetName).getFields()) {
            String fieldName = member.getFieldPath();

            // Direct fields only; cross-object paths in field sets are skipped
            if (fieldName.contains('.')) {
                continue;
            }

            Schema.SObjectField fieldToken = objectFields.get(fieldName);
            if (fieldToken == null) {
                continue;
            }

            Schema.DescribeFieldResult fieldDescribe = fieldToken.getDescribe();
            if (!fieldDescribe.isAccessible()) {
                continue;
            }

            String relationshipName = null;
            if (
                fieldDescribe.getType() == Schema.DisplayType.Reference &&
                !fieldDescribe.isNamePointing() &&
                String.isNotBlank(fieldDescribe.getRelationshipName())
            ) {
                relationshipName = fieldDescribe.getRelationshipName();
            }

            result.add(
                new FieldInfo(
                    member.getLabel(),
                    fieldName,
                    relationshipName,
                    fieldDescribe.getInlineHelpText(),
                    fieldDescribe.getType()
                )
            );
        }

        return result;
    }

    /**
     * @description Adds field API names (and parent Name paths for lookups) to the SOQL select set.
     * @param selectedFields Mutable set of SOQL field paths.
     * @param fields Field metadata list to collect from.
     */
    private static void addFieldNames(
        Set<String> selectedFields,
        List<FieldInfo> fields
    ) {
        for (FieldInfo field : fields) {
            selectedFields.add(field.fieldName);
            if (String.isNotBlank(field.relationshipName)) {
                selectedFields.add(field.relationshipName + '.Name');
            }
        }
    }

    /**
     * @description Converts an SObject record's values into TimelineField wrappers for LWC rendering.
     * @param record Queried SObject record.
     * @param fields Field metadata list describing which fields to extract.
     * @return List<TimelineField> Formatted field wrappers.
     */
    private static List<TimelineField> buildFields(
        SObject record,
        List<FieldInfo> fields
    ) {
        List<TimelineField> result = new List<TimelineField>();

        for (FieldInfo field : fields) {
            TimelineField item = new TimelineField();
            item.label = field.label;
            item.fieldName = field.fieldName;
            item.helpText = field.helpText;
            item.dataType = String.valueOf(field.dataType);

            if (String.isNotBlank(field.relationshipName)) {
                SObject parentRecord = record.getSObject(field.relationshipName);
                Object parentName = parentRecord != null ? parentRecord.get('Name') : null;
                item.value = parentName == null ? '' : String.valueOf(parentName);
            } else {
                Object fieldValue = record.get(field.fieldName);
                if (fieldValue == null) {
                    item.value = '';
                } else if (field.dataType == Schema.DisplayType.DateTime) {
                    item.value = ((Datetime) fieldValue).formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');
                } else {
                    item.value = String.valueOf(fieldValue);
                }
            }

            result.add(item);
        }

        return result;
    }

    /**
     * @description Legacy wrapper method retained for backwards compatibility with Achievement-only callers.
     * @param recordId Record ID of the current Consultant__c or Talent_Review__c page.
     * @param headerFieldSetName Field Set API name for the Achievement header area.
     * @param scoresFieldSetName Field Set API name for the Achievement scores area.
     * @param detailsFieldSetName Field Set API name for the Achievement details area.
     * @param sortOrder Year sort direction ('NEWEST' or 'OLDEST').
     * @return List<YearGroup> Year-grouped Achievement cards.
     * @throws AuraHandledException When inputs or configured Field Sets are invalid.
     */
    @AuraEnabled(cacheable=true)
    public static List<YearGroup> getAchievementTimeline(
        Id recordId,
        String headerFieldSetName,
        String scoresFieldSetName,
        String detailsFieldSetName,
        String sortOrder
    ) {
        List<TimelineYearGroup> genericGroups = getTimeline(
            recordId,
            'Achievement__c',
            'Consultant__c',
            'Date__c',
            null,
            headerFieldSetName,
            scoresFieldSetName,
            detailsFieldSetName,
            null,
            sortOrder
        );

        List<YearGroup> result = new List<YearGroup>();

        for (TimelineYearGroup genericGroup : genericGroups) {
            YearGroup oldGroup = new YearGroup();
            oldGroup.yearLabel = genericGroup.yearLabel;
            oldGroup.count = genericGroup.count;
            oldGroup.achievements = new List<AchievementCard>();

            for (TimelineRecord genericRecord : genericGroup.records) {
                AchievementCard oldCard = new AchievementCard();
                oldCard.recordId = genericRecord.recordId;
                oldCard.name = genericRecord.name;
                oldCard.headerFields = convertToAchievementFields(genericRecord.headerFields);
                oldCard.scoreFields = convertToAchievementFields(genericRecord.scoreFields);
                oldCard.detailFields = convertToAchievementFields(genericRecord.detailFields);
                oldGroup.achievements.add(oldCard);
            }

            result.add(oldGroup);
        }

        return result;
    }

    /**
     * @description Maps generic TimelineField wrappers to legacy AchievementField wrappers.
     * @param genericFields Generic field wrappers to convert.
     * @return List<AchievementField> Converted legacy field wrappers.
     */
    private static List<AchievementField> convertToAchievementFields(
        List<TimelineField> genericFields
    ) {
        List<AchievementField> result = new List<AchievementField>();

        for (TimelineField genericField : genericFields) {
            AchievementField oldField = new AchievementField();
            oldField.label = genericField.label;
            oldField.fieldName = genericField.fieldName;
            oldField.value = genericField.value;
            result.add(oldField);
        }

        return result;
    }

    /**
     * @description Legacy field wrapper retained for backwards compatibility.
     */
    public class AchievementField {
        @AuraEnabled
        public String label { get; set; }

        @AuraEnabled
        public String fieldName { get; set; }

        @AuraEnabled
        public String value { get; set; }
    }

    /**
     * @description Legacy card wrapper retained for backwards compatibility.
     */
    public class AchievementCard {
        @AuraEnabled
        public Id recordId { get; set; }

        @AuraEnabled
        public String name { get; set; }

        @AuraEnabled
        public List<AchievementField> headerFields { get; set; }

        @AuraEnabled
        public List<AchievementField> scoreFields { get; set; }

        @AuraEnabled
        public List<AchievementField> detailFields { get; set; }
    }

    /**
     * @description Legacy year group wrapper retained for backwards compatibility.
     */
    public class YearGroup {
        @AuraEnabled
        public String yearLabel { get; set; }

        @AuraEnabled
        public Integer count { get; set; }

        @AuraEnabled
        public List<AchievementCard> achievements { get; set; }
    }
}
