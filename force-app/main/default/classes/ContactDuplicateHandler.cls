/**
 * ContactDuplicateHandler
 * Handles duplicate detection logic for Contact records.
 * Checks duplicates by Email (primary), and First Name + Last Name + Phone (secondary).
 */
public with sharing class ContactDuplicateHandler {

    /**
     * Checks incoming contacts for duplicates before insert/update.
     * Adds an error on any Contact that would create a duplicate.
     *
     * @param newContacts   List of new/updated Contact records (Trigger.new)
     * @param oldContactMap Map of old Contact records (Trigger.oldMap), null on insert
     */
    public static void checkDuplicates(List<Contact> newContacts, Map<Id, Contact> oldContactMap) {

        Set<String> emailsToCheck = new Set<String>();
        Set<String> namePhoneKeys = new Set<String>();

        for (Contact c : newContacts) {
            if (oldContactMap != null) {
                Contact oldC = oldContactMap.get(c.Id);
                Boolean emailUnchanged     = (c.Email == oldC.Email);
                Boolean namePhoneUnchanged = (c.FirstName == oldC.FirstName &&
                                              c.LastName  == oldC.LastName  &&
                                              c.Phone     == oldC.Phone);
                if (emailUnchanged && namePhoneUnchanged) {
                    continue;
                }
            }

            if (String.isNotBlank(c.Email)) {
                emailsToCheck.add(c.Email.toLowerCase().trim());
            }

            if (String.isNotBlank(c.LastName)) {
                String key = buildNamePhoneKey(c.FirstName, c.LastName, c.Phone);
                namePhoneKeys.add(key);
            }
        }

        Map<String, Contact> existingByEmail     = new Map<String, Contact>();
        Map<String, Contact> existingByNamePhone = new Map<String, Contact>();

        if (!emailsToCheck.isEmpty() || !namePhoneKeys.isEmpty()) {
            List<Contact> existingContacts = [
                SELECT Id, FirstName, LastName, Email, Phone
                FROM   Contact
                WHERE  Email IN :emailsToCheck
                   OR  (LastName != null AND Phone != null)
                WITH   SECURITY_ENFORCED
            ];

            for (Contact ec : existingContacts) {
                if (String.isNotBlank(ec.Email)) {
                    existingByEmail.put(ec.Email.toLowerCase().trim(), ec);
                }
                String key = buildNamePhoneKey(ec.FirstName, ec.LastName, ec.Phone);
                if (namePhoneKeys.contains(key)) {
                    existingByNamePhone.put(key, ec);
                }
            }
        }

        Map<String, Contact> batchEmails    = new Map<String, Contact>();
        Map<String, Contact> batchNamePhone = new Map<String, Contact>();

        for (Contact c : newContacts) {
            if (oldContactMap != null) {
                Contact oldC = oldContactMap.get(c.Id);
                if (c.Email == oldC.Email &&
                    c.FirstName == oldC.FirstName &&
                    c.LastName  == oldC.LastName  &&
                    c.Phone     == oldC.Phone) {
                    continue;
                }
            }

            Boolean hasDuplicate = false;

            // --- Email duplicate check ---
            if (String.isNotBlank(c.Email)) {
                String normalizedEmail = c.Email.toLowerCase().trim();

                if (existingByEmail.containsKey(normalizedEmail)) {
                    Contact dup = existingByEmail.get(normalizedEmail);
                    if (c.Id == null || c.Id != dup.Id) {
                        c.addError(
                            'A contact with email "' + c.Email + '" already exists (Id: ' + dup.Id + '). ' +
                            'Please update the existing record instead of creating a duplicate.'
                        );
                        hasDuplicate = true;
                    }
                }

                if (!hasDuplicate && batchEmails.containsKey(normalizedEmail)) {
                    c.addError(
                        'Duplicate email "' + c.Email + '" found in the same operation. ' +
                        'Each contact must have a unique email address.'
                    );
                    hasDuplicate = true;
                }

                if (!hasDuplicate) {
                    batchEmails.put(normalizedEmail, c);
                }
            }

            // --- Name + Phone duplicate check ---
            if (!hasDuplicate && String.isNotBlank(c.LastName) && String.isNotBlank(c.Phone)) {
                String key = buildNamePhoneKey(c.FirstName, c.LastName, c.Phone);

                if (existingByNamePhone.containsKey(key)) {
                    Contact dup = existingByNamePhone.get(key);
                    if (c.Id == null || c.Id != dup.Id) {
                        c.addError(
                            'A contact with the same name and phone number already exists (Id: ' + dup.Id + '). ' +
                            'Please update the existing record instead of creating a duplicate.'
                        );
                        hasDuplicate = true;
                    }
                }

                if (!hasDuplicate && batchNamePhone.containsKey(key)) {
                    c.addError(
                        'Duplicate name + phone combination found in the same operation. ' +
                        'Each contact must have a unique name and phone combination.'
                    );
                    hasDuplicate = true;
                }

                if (!hasDuplicate) {
                    batchNamePhone.put(key, c);
                }
            }
        }
    }

    /**
     * Builds a composite key from first name, last name, and phone.
     */
    @TestVisible
    private static String buildNamePhoneKey(String firstName, String lastName, String phone) {
        String fn = String.isBlank(firstName) ? '' : firstName.toLowerCase().trim();
        String ln = String.isBlank(lastName)  ? '' : lastName.toLowerCase().trim();
        String ph = String.isBlank(phone)     ? '' : phone.replaceAll('[^0-9]', '');
        return fn + '|' + ln + '|' + ph;
    }
}
