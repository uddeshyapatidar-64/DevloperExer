/**
 * @author Uddeshya Patidar
 * @Date 2026-12-10
 * @group Timeline
 * @description Controller for TalentReviewProfilePdf and TalentReviewSavePdf Visualforce pages.
 *              Reuses ConsultantSummaryController and AchievementTimelineController data for the PDF.
 * @see ConsultantSummaryController
 * @see AchievementTimelineController
 */
public with sharing class TalentReviewProfileController {

    private Id stdRecordId;

    public Talent_Review__c review { get; private set; }
    public String consultantName { get; private set; }
    public String pdfFileName { get; private set; }
    public String generatedDateText { get; private set; }
    public List<ConsultantSummaryController.SummaryField> summaryFields { get; private set; }
    public List<AchievementTimelineController.TimelineYearGroup> ratingYears { get; private set; }
    public List<AchievementTimelineController.TimelineYearGroup> achievementYears { get; private set; }

    /**
     * @description Initializes PDF data for the Talent Review record referenced by the 'id' URL parameter.
     */
    public TalentReviewProfileController() {
        summaryFields = new List<ConsultantSummaryController.SummaryField>();
        ratingYears = new List<AchievementTimelineController.TimelineYearGroup>();
        achievementYears = new List<AchievementTimelineController.TimelineYearGroup>();
        generatedDateText = Datetime.now().format('MMM d, yyyy');

        String idParam = ApexPages.currentPage().getParameters().get('id');
        if (String.isBlank(idParam)) {
            pdfFileName = 'TalentReviewProfile.pdf';
            return;
        }

        Id reviewId = (Id) idParam;
        review = queryReview(reviewId);
        if (review == null) {
            pdfFileName = 'TalentReviewProfile.pdf';
            return;
        }

        consultantName = buildConsultantName(review);
        pdfFileName = buildFileName(review.Name, consultantName);

        Boolean isDownload = ApexPages.currentPage().getParameters().get('download') == '1';
        ApexPages.currentPage().getHeaders().put(
            'Content-Disposition',
            (isDownload ? 'attachment' : 'inline') + '; filename="' + pdfFileName + '"'
        );

        summaryFields = ConsultantSummaryController.getConsultantSummary(reviewId, 'Consultant_Summary').fields;
        ratingYears = AchievementTimelineController.getTimeline(
            reviewId, 'Review_Feedback__c', 'Consultant__c', 'Date__c',
            'Employer_Feedback', null, null, null, null, 'NEWEST', true
        );
        achievementYears = AchievementTimelineController.getTimeline(
            reviewId, 'Achievement__c', 'Consultant__c', 'Date__c',
            null, 'Achievement_Header', 'Achievement_Scores', 'Achievement_Details', null, 'NEWEST', false
        );
    }

    /**
     * @description StandardController extension constructor for Visualforce record actions.
     * @param stdController StandardController for the current Talent_Review__c record.
     */
    public TalentReviewProfileController(ApexPages.StandardController stdController) {
        this.stdRecordId = stdController.getId();
    }

    /**
     * @description Saves the profile PDF as a File on the Talent Review and redirects back to the record.
     * @return PageReference Redirect to the Talent_Review__c record page, or null on error.
     */
    public PageReference saveAndReturn() {
        try {
            saveProfilePdf(this.stdRecordId);
            PageReference ret = new PageReference('/' + this.stdRecordId);
            ret.setRedirect(true);
            return ret;
        } catch (Exception e) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, e.getMessage()));
            return null;
        }
    }

    /**
     * @description Renders the profile PDF and saves it as a Salesforce File on the Talent Review record.
     * @param recordId ID of the Talent_Review__c record.
     * @return String Saved PDF filename (e.g., TR-0001 - Consultant Name.pdf).
     */
    @AuraEnabled
    public static String saveProfilePdf(Id recordId) {
        Talent_Review__c rev = queryReview(recordId);
        if (rev == null) {
            throw new AuraHandledException('Talent Review record not found.');
        }

        String fileName = buildFileName(rev.Name, buildConsultantName(rev));
        PageReference pdfPage = Page.TalentReviewProfilePdf;
        pdfPage.getParameters().put('id', recordId);

        Blob pdfBlob = Test.isRunningTest() ? Blob.valueOf('PDF') : pdfPage.getContentAsPDF();

        ContentVersion cv = new ContentVersion();
        cv.Title = fileName.removeEnd('.pdf');
        cv.PathOnClient = fileName;
        cv.VersionData = pdfBlob;
        cv.FirstPublishLocationId = recordId;
        insert as user cv;

        return fileName;
    }

    private static Talent_Review__c queryReview(Id reviewId) {
        if (reviewId == null) {
            return null;
        }
        List<Talent_Review__c> rows = [
            SELECT Id, Name, Review_Year__c, Status__c, City__c, State__c, Country__c,
                   Employer__r.Name, Consultant__c, Consultant__r.Name,
                   Consultant__r.First_Name__c, Consultant__r.Last_Name__c
            FROM Talent_Review__c
            WHERE Id = :reviewId
            WITH USER_MODE
            LIMIT 1
        ];
        return rows.isEmpty() ? null : rows[0];
    }

    private static String buildConsultantName(Talent_Review__c rev) {
        if (rev.Consultant__r == null) {
            return 'Consultant';
        }
        String full = ((rev.Consultant__r.First_Name__c == null ? '' : rev.Consultant__r.First_Name__c) + ' ' +
            (rev.Consultant__r.Last_Name__c == null ? '' : rev.Consultant__r.Last_Name__c)).trim();
        return String.isNotBlank(full) ? full : rev.Consultant__r.Name;
    }

    private static String buildFileName(String reviewName, String cName) {
        String raw = (String.isBlank(reviewName) ? 'TalentReview' : reviewName) + ' - ' + cName;
        return raw.replaceAll('[\\\\/:*?"<>|]', '_') + '.pdf';
    }
}
