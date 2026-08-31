/**
 * ContactDuplicateHandlerTest
 * Unit tests for ContactDuplicateHandler — covers insert, update, and batch scenarios.
 */
@isTest
private class ContactDuplicateHandlerTest {

    private static Contact makeContact(String firstName, String lastName,
                                       String email, String phone) {
        return new Contact(
            FirstName = firstName,
            LastName  = lastName,
            Email     = email,
            Phone     = phone
        );
    }

    @isTest
    static void testNoDuplicates_passes() {
        Contact c = makeContact('Jane', 'Doe', 'jane.doe@example.com', '5551234567');
        Test.startTest();
        insert c;
        Test.stopTest();
        System.assertNotEquals(null, c.Id, 'Contact should be inserted without error');
    }

    @isTest
    static void testDuplicateEmail_blocked() {
        insert makeContact('John', 'Smith', 'john.smith@example.com', '5550000001');

        Contact dup = makeContact('Jon', 'Smyth', 'john.smith@example.com', '5550000002');
        Test.startTest();
        Database.SaveResult sr = Database.insert(dup, false);
        Test.stopTest();

        System.assert(!sr.isSuccess(), 'Insert should fail for duplicate email');
        System.assert(sr.getErrors()[0].getMessage().contains('already exists'),
                      'Error message should mention existing record');
    }

    @isTest
    static void testDuplicateNamePhone_blocked() {
        insert makeContact('Alice', 'Walker', 'alice1@example.com', '5551112222');

        Contact dup = makeContact('Alice', 'Walker', 'alice2@example.com', '5551112222');
        Test.startTest();
        Database.SaveResult sr = Database.insert(dup, false);
        Test.stopTest();

        System.assert(!sr.isSuccess(), 'Insert should fail for duplicate name+phone');
        System.assert(sr.getErrors()[0].getMessage().contains('already exists'),
                      'Error message should mention existing record');
    }

    @isTest
    static void testBatchDuplicateEmail_blocked() {
        List<Contact> batch = new List<Contact>{
            makeContact('Bob', 'A', 'bob@example.com', '5553331111'),
            makeContact('Bob', 'B', 'bob@example.com', '5553332222')
        };
        Test.startTest();
        List<Database.SaveResult> results = Database.insert(batch, false);
        Test.stopTest();

        Integer errorCount = 0;
        for (Database.SaveResult sr : results) {
            if (!sr.isSuccess()) errorCount++;
        }
        System.assert(errorCount >= 1, 'At least one record in the batch should fail due to duplicate email');
    }

    @isTest
    static void testUpdate_sameEmail_passes() {
        Contact c = makeContact('Carol', 'Jones', 'carol@example.com', '5554445555');
        insert c;
        c.FirstName = 'Caroline';
        Test.startTest();
        Database.SaveResult sr = Database.update(c, false);
        Test.stopTest();
        System.assert(sr.isSuccess(), 'Update keeping the same email should succeed');
    }

    @isTest
    static void testEmailCaseInsensitive_blocked() {
        insert makeContact('Dave', 'Li', 'Dave.Li@Example.COM', '5556667777');

        Contact dup = makeContact('David', 'Lee', 'dave.li@example.com', '5556668888');
        Test.startTest();
        Database.SaveResult sr = Database.insert(dup, false);
        Test.stopTest();

        System.assert(!sr.isSuccess(), 'Duplicate check should be case-insensitive for email');
    }

    @isTest
    static void testBuildNamePhoneKey() {
        String key1 = ContactDuplicateHandler.buildNamePhoneKey('Alice', 'Smith', '(555) 111-2222');
        String key2 = ContactDuplicateHandler.buildNamePhoneKey('alice', 'smith', '5551112222');
        System.assertEquals(key1, key2, 'Keys should match regardless of case or phone formatting');
    }
}
