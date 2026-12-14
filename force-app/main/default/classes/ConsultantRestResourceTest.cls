/**
 * @author Uddeshya Patidar
 * @Date 2026-12-14
 * @group Integration
 * @description Tests for ConsultantRestResource GET and POST endpoints.
 */
@IsTest
private class ConsultantRestResourceTest {

    @IsTest
    static void testCreateAndGetConsultantByEmail() {
        RestRequest postReq = new RestRequest();
        postReq.requestUri = '/services/apexrest/v1/consultants';
        postReq.httpMethod = 'POST';
        postReq.requestBody = Blob.valueOf(JSON.serialize(new Map<String, Object>{
            'firstName' => 'Priya',
            'lastName' => 'Nair',
            'email' => 'priya.nair@example.com',
            'dob' => '1995-06-15',
            'education' => 'BTech',
            'gender' => 'Female',
            'married' => false
        }));

        RestContext.request = postReq;
        RestContext.response = new RestResponse();

        Test.startTest();
        ConsultantRestResource.createConsultant();
        Assert.areEqual(201, RestContext.response.statusCode, RestContext.response.responseBody.toString());

        ConsultantRestResource.ConsultantDto created = (ConsultantRestResource.ConsultantDto) JSON.deserialize(
            RestContext.response.responseBody.toString(),
            ConsultantRestResource.ConsultantDto.class
        );
        Assert.isNotNull(created.id);
        Assert.areEqual('priya.nair@example.com', created.email);

        RestRequest getReq = new RestRequest();
        getReq.requestUri = '/services/apexrest/v1/consultants';
        getReq.httpMethod = 'GET';
        getReq.params.put('email', 'priya.nair@example.com');
        RestContext.request = getReq;
        RestContext.response = new RestResponse();

        ConsultantRestResource.getConsultantByEmail();
        Test.stopTest();

        Assert.areEqual(200, RestContext.response.statusCode);
        ConsultantRestResource.ConsultantDto fetched = (ConsultantRestResource.ConsultantDto) JSON.deserialize(
            RestContext.response.responseBody.toString(),
            ConsultantRestResource.ConsultantDto.class
        );
        Assert.areEqual(created.id, fetched.id);
        Assert.areEqual('Priya', fetched.firstName);
        Assert.areEqual('Nair', fetched.lastName);
    }

    @IsTest
    static void testGetValidationAndNotFound() {
        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        ConsultantRestResource.getConsultantByEmail();
        Assert.areEqual(400, RestContext.response.statusCode);

        req.params.put('email', 'missing@example.com');
        RestContext.response = new RestResponse();
        ConsultantRestResource.getConsultantByEmail();
        Assert.areEqual(404, RestContext.response.statusCode);
    }

    @IsTest
    static void testPostValidationErrors() {
        RestRequest req = new RestRequest();
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        ConsultantRestResource.createConsultant();
        Assert.areEqual(400, RestContext.response.statusCode);

        req.requestBody = Blob.valueOf('{"firstName":"OnlyFirst"}');
        RestContext.response = new RestResponse();
        ConsultantRestResource.createConsultant();
        Assert.areEqual(400, RestContext.response.statusCode);

        req.requestBody = Blob.valueOf(JSON.serialize(new Map<String, Object>{
            'firstName' => 'Young',
            'lastName' => 'User',
            'email' => 'young@example.com',
            'dob' => String.valueOf(Date.today().addYears(-10))
        }));
        RestContext.response = new RestResponse();
        ConsultantRestResource.createConsultant();
        Assert.areEqual(400, RestContext.response.statusCode);
    }
}
