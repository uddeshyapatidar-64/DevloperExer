/**
 * @author Uddeshya Patidar
 * @Date 2026-12-14
 * @group Integration
 * @description Inbound Apex REST endpoint to look up a Consultant__c by email (GET)
 *              and create a new Consultant__c record (POST).
 */
@RestResource(urlMapping='/v1/consultants/*')
global with sharing class ConsultantRestResource {

    global class ConsultantDto {
        public Id id;
        public String consultantNumber;
        public String firstName;
        public String lastName;
        public String email;
        public Date dob;
        public Decimal age;
        public String education;
        public String gender;
        public Boolean married;
    }

    /**
     * @description Retrieves a Consultant__c record matching the ?email= query parameter.
     */
    @HttpGet
    global static void getConsultantByEmail() {
        String email = RestContext.request.params.get('email');
        if (String.isBlank(email)) {
            writeJson(400, new Map<String, String>{ 'error' => 'Query parameter "email" is required.' });
            return;
        }

        List<Consultant__c> rows = [
            SELECT Id, Name, First_Name__c, Last_Name__c, Email__c, DOB__c, Age__c,
                   Education__c, Gender__c, Married__c
            FROM Consultant__c
            WHERE Email__c = :email.trim()
            WITH USER_MODE
            LIMIT 1
        ];

        if (rows.isEmpty()) {
            writeJson(404, new Map<String, String>{ 'error' => 'Consultant not found for email: ' + email });
            return;
        }

        writeJson(200, toDto(rows[0]));
    }

    /**
     * @description Creates a new Consultant__c record from the JSON request body.
     */
    @HttpPost
    global static void createConsultant() {
        try {
            String rawBody = RestContext.request.requestBody == null
                ? ''
                : RestContext.request.requestBody.toString();

            if (String.isBlank(rawBody)) {
                writeJson(400, new Map<String, String>{ 'error' => 'Request body is required.' });
                return;
            }

            ConsultantDto input = (ConsultantDto) JSON.deserialize(rawBody, ConsultantDto.class);
            if (String.isBlank(input.lastName) || String.isBlank(input.email)) {
                writeJson(400, new Map<String, String>{ 'error' => 'Fields "lastName" and "email" are required.' });
                return;
            }

            Consultant__c consultant = new Consultant__c(
                First_Name__c = input.firstName,
                Last_Name__c = input.lastName,
                Email__c = input.email.trim(),
                DOB__c = input.dob,
                Education__c = input.education,
                Gender__c = input.gender,
                Married__c = input.married == true
            );
            insert as user consultant;

            Consultant__c saved = [
                SELECT Id, Name, First_Name__c, Last_Name__c, Email__c, DOB__c, Age__c,
                       Education__c, Gender__c, Married__c
                FROM Consultant__c
                WHERE Id = :consultant.Id
                WITH USER_MODE
                LIMIT 1
            ];
            writeJson(201, toDto(saved));
        } catch (Exception ex) {
            writeJson(400, new Map<String, String>{ 'error' => ex.getMessage() });
        }
    }

    private static ConsultantDto toDto(Consultant__c c) {
        ConsultantDto dto = new ConsultantDto();
        dto.id = c.Id;
        dto.consultantNumber = c.Name;
        dto.firstName = c.First_Name__c;
        dto.lastName = c.Last_Name__c;
        dto.email = c.Email__c;
        dto.dob = c.DOB__c;
        dto.age = c.Age__c;
        dto.education = c.Education__c;
        dto.gender = c.Gender__c;
        dto.married = c.Married__c;
        return dto;
    }

    private static void writeJson(Integer statusCode, Object payload) {
        RestContext.response.statusCode = statusCode;
        RestContext.response.addHeader('Content-Type', 'application/json');
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(payload));
    }
}
