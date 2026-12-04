/**
 * @author Uddeshya Patidar
 * @date 2026-12-03
 *
 * @group Employer Management
 *
 * @description Exposes employer search functionality to the
 *              Employer Search Lightning Web Component.
 *
 * @see EmployerSearchCursor
 */
public with sharing class EmployerSearchController {

    /**
     * @description Searches employers using the supplied filters,
     *              sorting preferences and page number.
     *
     * @param name Employer name.
     * @param domain Employer domain.
     * @param industry Employer industry.
     * @param billingCity Employer billing city.
     * @param pageNumber Requested page number.
     * @param sortField Sorting field.
     * @param sortDirection Sorting direction.
     *
     * @return EmployerSearchCursor.SearchResult
     */
    @AuraEnabled
    public static EmployerSearchCursor.SearchResult searchEmployers(
        String name,
        String domain,
        String industry,
        String billingCity,
        Integer pageNumber,
        String sortField,
        String sortDirection
    ) {

        try {
            return EmployerSearchCursor.fetchEmployers(
                name,
                domain,
                industry,
                billingCity,
                pageNumber,
                sortField,
                sortDirection
            );

        } catch (Exception exceptionError) {

            throw new AuraHandledException(
                'Unable to search employers: ' +
                exceptionError.getMessage()
            );
        }
    }
}
