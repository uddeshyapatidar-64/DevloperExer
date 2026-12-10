/**
 * @author Uddeshya Patidar
 * @Date 2026-12-09
 * @group Timeline
 * @description Generic Apex controller for achievementByYear. Queries consultant-related
 *              records, resolves Field Sets, groups records by year, and computes optional
 *              rating averages and linked achievement counts for Employer Feedback.
 * @see AchievementFieldSetPicklist
 * @see ReviewFeedbackFieldSetPicklist
 */
public with sharing class AchievementTimelineController {

    private static final List<String> RATING_FIELDS = new List<String>{
        'Technical_Skill_Rating__c',
        'Communication_Rating__c',
        'Teamwork_Rating__c',
        'Client_Impact_Rating__c',
        'Overall_Rating__c'
    };

    public class TimelineField {
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String fieldName { get; set; }
        @AuraEnabled public String value { get; set; }
        @AuraEnabled public String helpText { get; set; }
        @AuraEnabled public String dataType { get; set; }
    }

    public class TimelineRecord {
        @AuraEnabled public Id recordId { get; set; }
        @AuraEnabled public Id consultantId { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public List<TimelineField> headerFields { get; set; }
        @AuraEnabled public List<TimelineField> scoreFields { get; set; }
        @AuraEnabled public List<TimelineField> detailFields { get; set; }
        @AuraEnabled public List<TimelineField> fields { get; set; }
        @AuraEnabled public Decimal technicalSkillRating { get; set; }
        @AuraEnabled public Decimal communicationRating { get; set; }
        @AuraEnabled public Decimal teamworkRating { get; set; }
        @AuraEnabled public Decimal clientImpactRating { get; set; }
        @AuraEnabled public Decimal overallRating { get; set; }
        @AuraEnabled public Integer achievementCount { get; set; }
    }

    public class TimelineYearGroup {
        @AuraEnabled public String yearLabel { get; set; }
        @AuraEnabled public Integer count { get; set; }
        @AuraEnabled public List<TimelineRecord> records { get; set; }
        @AuraEnabled public Decimal avgTechnicalSkill { get; set; }
        @AuraEnabled public Decimal avgCommunication { get; set; }
        @AuraEnabled public Decimal avgTeamwork { get; set; }
        @AuraEnabled public Decimal avgClientImpact { get; set; }
        @AuraEnabled public Decimal avgOverall { get; set; }
    }

    private class FieldInfo {
        String label;
        String fieldPath;
        String lookupRelName;
        String helpText;
        Schema.DisplayType dataType;

        FieldInfo(String label, String fieldPath, String lookupRelName, String helpText, Schema.DisplayType dataType) {
            this.label = label;
            this.fieldPath = fieldPath;
            this.lookupRelName = lookupRelName;
            this.helpText = helpText;
            this.dataType = dataType;
        }
    }

    /**
     * @description Queries consultant records for the configured object/Field Sets and groups them by year.
     * @param recordId Current Consultant__c or Talent_Review__c record ID.
     * @param objectApiName Target SObject API name (e.g., Achievement__c, Review_Feedback__c).
     * @param consultantFieldApiName Lookup/Master-Detail field API name referencing Consultant__c.
     * @param dateFieldApiName Date or DateTime field API name used for year grouping.
     * @param recordTypeDeveloperName Optional RecordType DeveloperName filter.
     * @param headerFieldSetName Optional Field Set for card header fields.
     * @param scoresFieldSetName Optional Field Set for Achievement score fields.
     * @param detailsFieldSetName Optional Field Set for Achievement detail fields.
     * @param feedbackFieldSetName Optional Field Set for Feedback body fields.
     * @param sortOrder Year sort direction ('NEWEST' or 'OLDEST').
     * @param includeFeedbackExtras Loads ratings, year averages, and linked achievement counts when true.
     * @return List<TimelineYearGroup> Sorted year groups containing formatted timeline records.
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
        String sortOrder,
        Boolean includeFeedbackExtras
    ) {
        Id consultantId = ConsultantSummaryController.resolveConsultantId(recordId);
        if (consultantId == null) {
            return new List<TimelineYearGroup>();
        }

        Schema.SObjectType targetType = String.isBlank(objectApiName)
            ? null
            : Schema.getGlobalDescribe().get(objectApiName);
        if (targetType == null) {
            throw new AuraHandledException('Configured object not found: ' + objectApiName);
        }

        Schema.DescribeSObjectResult objDescribe = targetType.getDescribe();
        Map<String, Schema.SObjectField> objFields = objDescribe.fields.getMap();
        if (!objFields.containsKey(consultantFieldApiName) || !objFields.containsKey(dateFieldApiName)) {
            throw new AuraHandledException('Invalid Consultant or Date field configuration.');
        }

        Map<String, List<FieldInfo>> fsMap = new Map<String, List<FieldInfo>>{
            'header' => getFieldSetFields(objDescribe, headerFieldSetName),
            'scores' => getFieldSetFields(objDescribe, scoresFieldSetName),
            'details' => getFieldSetFields(objDescribe, detailsFieldSetName),
            'feedback' => getFieldSetFields(objDescribe, feedbackFieldSetName)
        };

        Boolean hasName = objFields.containsKey('Name');
        Set<String> selectFields = new Set<String>{ 'Id', consultantFieldApiName, dateFieldApiName };
        if (hasName) {
            selectFields.add('Name');
        }
        for (List<FieldInfo> infos : fsMap.values()) {
            for (FieldInfo f : infos) {
                selectFields.add(f.fieldPath);
                if (String.isNotBlank(f.lookupRelName)) {
                    selectFields.add(f.lookupRelName + '.Name');
                }
            }
        }

        Boolean loadExtras = includeFeedbackExtras == true && objectApiName.equalsIgnoreCase('Review_Feedback__c');
        if (loadExtras) {
            for (String rf : RATING_FIELDS) {
                if (objFields.containsKey(rf) && objFields.get(rf).getDescribe().isAccessible()) {
                    selectFields.add(rf);
                }
            }
        }

        String query = 'SELECT ' + String.join(new List<String>(selectFields), ', ') +
            ' FROM ' + objDescribe.getName() +
            ' WHERE ' + consultantFieldApiName + ' = :consultantId';

        if (!String.isBlank(recordTypeDeveloperName) && objFields.containsKey('RecordTypeId')) {
            query += ' AND RecordType.DeveloperName = :recordTypeDeveloperName';
        }

        String dir = (sortOrder != null && sortOrder.equalsIgnoreCase('OLDEST')) ? 'ASC' : 'DESC';
        query += ' ORDER BY ' + dateFieldApiName + ' ' + dir;

        List<SObject> records = Database.query(query, AccessLevel.USER_MODE);
        Map<Id, Integer> achCounts = (loadExtras && !records.isEmpty())
            ? getLinkedAchievementCounts(records)
            : new Map<Id, Integer>();

        return groupByYear(records, dateFieldApiName, objFields.get(dateFieldApiName).getDescribe().getType(),
            consultantId, hasName, fsMap, selectFields, loadExtras, achCounts, dir);
    }

    private static List<TimelineYearGroup> groupByYear(
        List<SObject> records,
        String dateField,
        Schema.DisplayType dateType,
        Id consultantId,
        Boolean hasName,
        Map<String, List<FieldInfo>> fsMap,
        Set<String> selectFields,
        Boolean loadExtras,
        Map<Id, Integer> achCounts,
        String dir
    ) {
        Map<Integer, TimelineYearGroup> byYear = new Map<Integer, TimelineYearGroup>();
        Map<String, List<SObject>> rawByLabel = new Map<String, List<SObject>>();
        TimelineYearGroup undated;

        for (SObject rec : records) {
            Object dt = rec.get(dateField);
            Integer yr = dt == null ? null : (dateType == Schema.DisplayType.Date ? ((Date) dt).year() : ((Datetime) dt).year());
            String label = yr == null ? 'Undated' : String.valueOf(yr);

            TimelineYearGroup grp;
            if (yr == null) {
                if (undated == null) {
                    undated = initGroup(label);
                }
                grp = undated;
            } else {
                if (!byYear.containsKey(yr)) {
                    byYear.put(yr, initGroup(label));
                }
                grp = byYear.get(yr);
            }

            if (!rawByLabel.containsKey(label)) {
                rawByLabel.put(label, new List<SObject>());
            }
            rawByLabel.get(label).add(rec);

            TimelineRecord item = new TimelineRecord();
            item.recordId = (Id) rec.get('Id');
            item.consultantId = consultantId;
            item.name = hasName ? String.valueOf(rec.get('Name')) : '';
            item.headerFields = buildFields(rec, fsMap.get('header'));
            item.scoreFields = buildFields(rec, fsMap.get('scores'));
            item.detailFields = buildFields(rec, fsMap.get('details'));
            item.fields = buildFields(rec, fsMap.get('feedback'));

            if (loadExtras) {
                item.technicalSkillRating = selectFields.contains('Technical_Skill_Rating__c') ? (Decimal) rec.get('Technical_Skill_Rating__c') : null;
                item.communicationRating = selectFields.contains('Communication_Rating__c') ? (Decimal) rec.get('Communication_Rating__c') : null;
                item.teamworkRating = selectFields.contains('Teamwork_Rating__c') ? (Decimal) rec.get('Teamwork_Rating__c') : null;
                item.clientImpactRating = selectFields.contains('Client_Impact_Rating__c') ? (Decimal) rec.get('Client_Impact_Rating__c') : null;
                item.overallRating = selectFields.contains('Overall_Rating__c') ? (Decimal) rec.get('Overall_Rating__c') : null;
                item.achievementCount = achCounts.containsKey(item.recordId) ? achCounts.get(item.recordId) : 0;
            }

            grp.records.add(item);
            grp.count++;
        }

        List<Integer> years = new List<Integer>(byYear.keySet());
        years.sort();
        List<TimelineYearGroup> result = new List<TimelineYearGroup>();

        if (dir == 'DESC') {
            for (Integer i = years.size() - 1; i >= 0; i--) {
                result.add(byYear.get(years[i]));
            }
        } else {
            for (Integer yr : years) {
                result.add(byYear.get(yr));
            }
        }
        if (undated != null) {
            result.add(undated);
        }

        if (loadExtras) {
            for (TimelineYearGroup grp : result) {
                List<SObject> yrRecs = rawByLabel.get(grp.yearLabel);
                grp.avgTechnicalSkill = avgRating(yrRecs, selectFields, 'Technical_Skill_Rating__c');
                grp.avgCommunication = avgRating(yrRecs, selectFields, 'Communication_Rating__c');
                grp.avgTeamwork = avgRating(yrRecs, selectFields, 'Teamwork_Rating__c');
                grp.avgClientImpact = avgRating(yrRecs, selectFields, 'Client_Impact_Rating__c');
                grp.avgOverall = avgRating(yrRecs, selectFields, 'Overall_Rating__c');
            }
        }
        return result;
    }

    private static TimelineYearGroup initGroup(String label) {
        TimelineYearGroup grp = new TimelineYearGroup();
        grp.yearLabel = label;
        grp.count = 0;
        grp.records = new List<TimelineRecord>();
        return grp;
    }

    private static Decimal avgRating(List<SObject> recs, Set<String> selectFields, String fieldName) {
        if (recs == null || !selectFields.contains(fieldName)) {
            return null;
        }
        Decimal total = 0;
        Integer cnt = 0;
        for (SObject r : recs) {
            Decimal val = (Decimal) r.get(fieldName);
            if (val != null) {
                total += val;
                cnt++;
            }
        }
        return cnt == 0 ? null : (total / cnt).setScale(2, RoundingMode.HALF_UP);
    }

    private static Map<Id, Integer> getLinkedAchievementCounts(List<SObject> feedbackRecords) {
        Set<Id> ids = new Set<Id>();
        for (SObject r : feedbackRecords) {
            ids.add((Id) r.get('Id'));
        }
        Map<Id, Integer> counts = new Map<Id, Integer>();
        for (AggregateResult agg : [
            SELECT Review_Feedback__c fid, COUNT(Id) cnt
            FROM Achievement__c
            WHERE Review_Feedback__c IN :ids
            WITH USER_MODE
            GROUP BY Review_Feedback__c
        ]) {
            counts.put((Id) agg.get('fid'), (Integer) agg.get('cnt'));
        }
        return counts;
    }

    private static List<FieldInfo> getFieldSetFields(Schema.DescribeSObjectResult objDescribe, String fieldSetName) {
        if (String.isBlank(fieldSetName)) {
            return new List<FieldInfo>();
        }
        Schema.FieldSet fs = objDescribe.fieldSets.getMap().get(fieldSetName);
        if (fs == null) {
            throw new AuraHandledException('Field Set not found: ' + fieldSetName);
        }

        List<FieldInfo> result = new List<FieldInfo>();
        for (Schema.FieldSetMember member : fs.getFields()) {
            String path = member.getFieldPath();
            Schema.DescribeFieldResult d = member.getSObjectField().getDescribe();
            if (path.countMatches('.') > 1 || !d.isAccessible()) {
                continue;
            }
            String lookupRel = (!path.contains('.') && d.getType() == Schema.DisplayType.Reference &&
                !d.isNamePointing() && String.isNotBlank(d.getRelationshipName()))
                ? d.getRelationshipName()
                : null;
            result.add(new FieldInfo(member.getLabel(), path, lookupRel, d.getInlineHelpText(), d.getType()));
        }
        return result;
    }

    private static List<TimelineField> buildFields(SObject record, List<FieldInfo> fields) {
        List<TimelineField> result = new List<TimelineField>();
        for (FieldInfo f : fields) {
            TimelineField item = new TimelineField();
            item.label = f.label;
            item.fieldName = f.fieldPath;
            item.helpText = f.helpText;
            item.dataType = String.valueOf(f.dataType);

            Object val;
            if (f.fieldPath.contains('.')) {
                List<String> parts = f.fieldPath.split('\\.');
                SObject parentRec = record.getSObject(parts[0]);
                val = parentRec == null ? null : parentRec.get(parts[1]);
            } else if (String.isNotBlank(f.lookupRelName)) {
                SObject parentRec = record.getSObject(f.lookupRelName);
                val = parentRec == null ? null : parentRec.get('Name');
            } else {
                val = record.get(f.fieldPath);
            }

            item.value = val == null ? '' : (f.dataType == Schema.DisplayType.DateTime
                ? ((Datetime) val).formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'')
                : String.valueOf(val));
            result.add(item);
        }
        return result;
    }
}
