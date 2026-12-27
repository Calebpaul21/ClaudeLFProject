trigger ContactCountTrigger on Contact (after insert, after update, after delete, after undelete) {
    ContactCountHandler.updateCounts(Trigger.new, Trigger.oldMap);
}
