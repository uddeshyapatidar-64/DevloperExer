/**
 * @author Uddeshya Patidar
 * @date 2026-12-03
 *
 * @group Employer Management
 *
 * @description Test class for EmployerSearchCursor.
 *              Covers filtering, pagination, sorting,
 *              and empty search results.
 *
 * @see EmployerSearchCursor
 */
@IsTest
private class EmployerSearchCursorTest {

    /**
     * @description Creates employer records used by all test methods.
     */
    @TestSetup
    static void createTestData() {

        List<Account> employers = new List<Account>();

        for (Integer i = 1; i <= 15; i++) {

            employers.add(new Account(
                Name = 'Employer ' + i,
                Domain__c = i <= 10 ? 'IT' : 'Finance',
                Industry = 'Technology',
                BillingCity = i <= 10 ? 'Jaipur' : 'Delhi'
            ));
        }

        insert employers;
    }

    /**
     * @description Verifies that the first page returns 10 records
     *              and the second page returns the remaining 5.
     */
    @IsTest
    static void testPagination() {

        Test.startTest();

        EmployerSearchCursor.SearchResult firstPage =
            EmployerSearchCursor.fetchEmployers(
                null, null, null, null,
                1, 'Name', 'ASC'
            );

        EmployerSearchCursor.SearchResult secondPage =
            EmployerSearchCursor.fetchEmployers(
                null, null, null, null,
                2, 'Name', 'ASC'
            );

        Test.stopTest();

        System.assertEquals(15, firstPage.totalRecords);
        System.assertEquals(2, firstPage.totalPages);
        System.assertEquals(10, firstPage.employers.size());
        System.assertEquals(1, firstPage.currentPage);
        System.assertEquals(false, firstPage.hasPrevious);
        System.assertEquals(true, firstPage.hasNext);

        System.assertEquals(5, secondPage.employers.size());
        System.assertEquals(2, secondPage.currentPage);
        System.assertEquals(true, secondPage.hasPrevious);
        System.assertEquals(false, secondPage.hasNext);
    }

    /**
     * @description Verifies that employer filters return matching records.
     */
    @IsTest
    static void testEmployerFilters() {

        Test.startTest();

        EmployerSearchCursor.SearchResult result =
            EmployerSearchCursor.fetchEmployers(
                'Employer',
                'IT',
                'Technology',
                'Jaipur',
                1,
                'Name',
                'ASC'
            );

        Test.stopTest();

        System.assertEquals(10, result.totalRecords);
        System.assertEquals(10, result.employers.size());

        for (Account employer : result.employers) {
            System.assert(employer.Name.contains('Employer'));
            System.assertEquals('IT', employer.Domain__c);
            System.assertEquals('Technology', employer.Industry);
            System.assertEquals('Jaipur', employer.BillingCity);
        }
    }

    /**
     * @description Verifies that records are returned in descending order.
     */
    @IsTest
    static void testDescendingSorting() {

        Test.startTest();

        EmployerSearchCursor.SearchResult result =
            EmployerSearchCursor.fetchEmployers(
                null, null, null, null,
                1, 'Name', 'DESC'
            );

        Test.stopTest();

        System.assertEquals(10, result.employers.size());

        System.assertEquals(
            'Employer 9',
            result.employers[0].Name
        );

        System.assertEquals(
            'Employer 8',
            result.employers[1].Name
        );
    }

    /**
     * @description Verifies that a search with no matching records
     *              returns an empty result.
     */
    @IsTest
    static void testNoMatchingRecords() {

        Test.startTest();

        EmployerSearchCursor.SearchResult result =
            EmployerSearchCursor.fetchEmployers(
                'NonExistingEmployer',
                null, null, null,
                1, 'Name', 'ASC'
            );

        Test.stopTest();

        System.assertEquals(0, result.totalRecords);
        System.assertEquals(0, result.totalPages);
        System.assertEquals(0, result.employers.size());
        System.assertEquals(false, result.hasPrevious);
        System.assertEquals(false, result.hasNext);
    }

    /**
     * @description Verifies that a page number beyond the available
     *              pages is adjusted to the last available page.
     */
    @IsTest
    static void testPageNumberBeyondAvailablePages() {

        Test.startTest();

        EmployerSearchCursor.SearchResult result =
            EmployerSearchCursor.fetchEmployers(
                null, null, null, null,
                10, 'Name', 'ASC'
            );

        Test.stopTest();

        System.assertEquals(2, result.currentPage);
        System.assertEquals(5, result.employers.size());
        System.assertEquals(false, result.hasNext);
        System.assertEquals(true, result.hasPrevious);
    }

    /**
     * @description Verifies that null and invalid page numbers
     *              default to the first page.
     */
    @IsTest
    static void testInvalidPageNumber() {

        Test.startTest();

        EmployerSearchCursor.SearchResult nullPage =
            EmployerSearchCursor.fetchEmployers(
                null, null, null, null,
                null, 'Name', 'ASC'
            );

        EmployerSearchCursor.SearchResult invalidPage =
            EmployerSearchCursor.fetchEmployers(
                null, null, null, null,
                0, 'Name', 'ASC'
            );

        Test.stopTest();

        System.assertEquals(1, nullPage.currentPage);
        System.assertEquals(1, invalidPage.currentPage);
    }
}
