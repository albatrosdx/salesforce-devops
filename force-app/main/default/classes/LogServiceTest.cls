@isTest
private class LogServiceTest {

    @isTest
    static void testErrorWithException() {
        Exception caught;
        try {
            Integer i = null;
            Integer j = i + 1;
        } catch (Exception e) {
            caught = e;
        }

        Test.startTest();
        LogService.error('LogServiceTest', 'testErrorWithException', caught);
        Test.stopTest();
        // イベント発行が例外を投げないことを確認（トリガーは ErrorLogEventTriggerTest で検証）
    }

    @isTest
    static void testErrorWithRecordId() {
        User u = [SELECT Id FROM User LIMIT 1];
        Exception caught;
        try {
            Integer i = null;
            Integer j = i + 1;
        } catch (Exception e) {
            caught = e;
        }

        Test.startTest();
        LogService.error('LogServiceTest', 'testErrorWithRecordId', caught, u.Id);
        Test.stopTest();
    }
}
