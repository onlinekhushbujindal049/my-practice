/**
 * ContactDuplicateTrigger
 * Fires before insert and before update to prevent duplicate Contact records.
 */
trigger ContactDuplicateTrigger on Contact (before insert, before update) {
    ContactDuplicateHandler.checkDuplicates(Trigger.new, Trigger.oldMap);
}
