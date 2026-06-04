@isTest
private class LogServiceInvocableTest {

    @isTest
    static void testLogErrorFromFlow() {
        LogServiceInvocable.LogRequest req = new LogServiceInvocable.LogRequest();
        req.className = 'MyFlow';
        req.methodName = 'Handle_Error_Element';
        req.message = 'フローで発生したエラー';
        req.stackTrace = 'Flow: MyFlow - Element: Handle_Error_Element';
        req.recordId = null;

        Test.startTest();
        LogServiceInvocable.logError(new List<LogServiceInvocable.LogRequest>{ req });
        Test.stopTest();
    }

    @isTest
    static void testLogErrorWithRecordId() {
        User u = [SELECT Id FROM User LIMIT 1];

        LogServiceInvocable.LogRequest req = new LogServiceInvocable.LogRequest();
        req.className = 'MyFlow';
        req.methodName = 'Handle_Error_Element';
        req.message = 'レコードID付きエラー';
        req.stackTrace = null;
        req.recordId = u.Id;

        Test.startTest();
        LogServiceInvocable.logError(new List<LogServiceInvocable.LogRequest>{ req });
        Test.stopTest();
    }
}
