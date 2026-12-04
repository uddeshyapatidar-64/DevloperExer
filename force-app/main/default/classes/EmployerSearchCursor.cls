/**
 * @author Uddeshya Patidar
 * @date 2026-12-03
 *
 * @group Employer Management
 *
 * @description Handles server-side employer searching and
 *              pagination using Salesforce PaginationCursor.
 *
 * @see EmployerSearchController
 */
public with sharing class EmployerSearchCursor {

    private static final Integer PAGE_SIZE = 10;

    /**
     * @description Represents the result of an employer search.
     */
    public class SearchResult {

        @AuraEnabled
        public List<Account> employers { get; set; }

        @AuraEnabled
        public Integer totalRecords { get; set; }

        @AuraEnabled
        public Integer totalPages { get; set; }

        @AuraEnabled
        public Integer currentPage { get; set; }

        @AuraEnabled
        public Boolean hasPrevious { get; set; }

        @AuraEnabled
        public Boolean hasNext { get; set; }
    }

    /**
     * @description Retrieves a requested page of employers using
     *              Salesforce's native PaginationCursor.
     *
     * @param name Employer name filter.
     * @param domain Employer domain filter.
     * @param industry Employer industry filter.
     * @param billingCity Employer billing city filter.
     * @param pageNumber Requested page (1-based).
     * @param sortField Field used for sorting.
     * @param sortDirection ASC or DESC.
     *
     * @return SearchResult containing the requested records
     *         and pagination information.
     */
    public static SearchResult fetchEmployers(
        String name,
        String domain,
        String industry,
        String billingCity,
        Integer pageNumber,
        String sortField,
        String sortDirection
    ) {

        // Normalize pagination input.
        pageNumber = pageNumber == null || pageNumber < 1 ? 1 : pageNumber;

        Map<String, String> sortableFields = new Map<String, String>{
            'Name' => 'Name',
            'Domain__c' => 'Domain__c',
            'Industry' => 'Industry',
            'BillingCity' => 'BillingCity'
        };

        String selectedSortField =
            sortableFields.containsKey(sortField)
                ? sortableFields.get(sortField)
                : 'Name';

        String selectedDirection =
            sortDirection != null &&
            sortDirection.toUpperCase() == 'DESC'
                ? 'DESC'
                : 'ASC';

        // Build dynamic SOQL.
        String query =
            'SELECT Id, Name, Domain__c, Industry, BillingCity ' +
            'FROM Account WHERE Id != null';

        Map<String, Object> bindValues =
            new Map<String, Object>();

        // Apply employer name filter.
        if (String.isNotBlank(name)) {
            query += ' AND Name LIKE :nameFilter';

            bindValues.put(
                'nameFilter',
                '%' + name.trim() + '%'
            );
        }

        // Apply domain filter.
        if (String.isNotBlank(domain)) {
            query += ' AND Domain__c LIKE :domainFilter';

            bindValues.put(
                'domainFilter',
                '%' + domain.trim() + '%'
            );
        }

        // Apply industry filter.
        if (String.isNotBlank(industry)) {
            query += ' AND Industry = :industryFilter';

            bindValues.put(
                'industryFilter',
                industry.trim()
            );
        }

        // Apply billing city filter.
        if (String.isNotBlank(billingCity)) {
            query += ' AND BillingCity LIKE :cityFilter';

            bindValues.put(
                'cityFilter',
                '%' + billingCity.trim() + '%'
            );
        }

        // Add deterministic sorting.
        query += ' ORDER BY ' + selectedSortField +
                 ' ' + selectedDirection + ', Id ASC';

        // Create native Salesforce pagination cursor.
        Database.PaginationCursor cursor =
            Database.getPaginationCursorWithBinds(
                query,
                bindValues,
                AccessLevel.USER_MODE
            );

        // Get total matching records.
        Integer totalRecords = cursor.getNumRecords();

        // Calculate total pages.
        Integer totalPages = totalRecords == 0
            ? 0
            : (Integer)Math.ceil(
                (Decimal)totalRecords / PAGE_SIZE
            );

        SearchResult result = new SearchResult();

        // Handle searches with no matching employers.
        if (totalRecords == 0) {

            result.employers = new List<Account>();
            result.totalRecords = 0;
            result.totalPages = 0;
            result.currentPage = 1;
            result.hasPrevious = false;
            result.hasNext = false;

            return result;
        }

        // Keep requested page within valid boundaries.
        if (pageNumber > totalPages) {
            pageNumber = totalPages;
        }

        // Calculate zero-based starting index.
        Integer startIndex = (pageNumber - 1) * PAGE_SIZE;

        // Calculate the number of remaining records.
        Integer remainingRecords = totalRecords - startIndex;

        // Fetch only available records, up to PAGE_SIZE.
        Integer recordsToFetch = Math.min(
            PAGE_SIZE,
            remainingRecords
        );

        // Fetch the requested page.
        Database.CursorFetchResult fetchResult =
            cursor.fetchPage(startIndex, recordsToFetch);

        // Populate employer records.
        result.employers =
            (List<Account>)fetchResult.getRecords();

        // Populate pagination information.
        result.totalRecords = totalRecords;
        result.totalPages = totalPages;
        result.currentPage = pageNumber;
        result.hasPrevious = pageNumber > 1;
        result.hasNext = pageNumber < totalPages;

        return result;
    }
}
