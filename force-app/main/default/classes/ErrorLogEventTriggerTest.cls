@isTest
private class ErrorLogEventTriggerTest {

    @isTest
    static void testTriggerCreatesLogRecord() {
        Error_Log_Event__e event = new Error_Log_Event__e(
            Class_Name__c = 'TriggerTestClass',
            Method_Name__c = 'triggerTestMethod',
            Message__c = 'テスト用エラーメッセージ',
            Stack_Trace__c = 'Class.TriggerTestClass.triggerTestMethod: line 10, column 1',
            User_Id__c = UserInfo.getUserId(),
            Occurred_At__c = System.now(),
            Record_Id__c = null
        );

        Test.startTest();
        Database.SaveResult result = EventBus.publish(event);
        Assert.isTrue(result.isSuccess(), 'プラットフォームイベントの発行に成功すること');

        // Platform Event トリガーをテスト内で同期的に発火させる
        Test.getEventBus().deliver();
        Test.stopTest();

        List<Error_Log__c> logs = [
            SELECT Id, Class_Name__c, Method_Name__c, Message__c
            FROM Error_Log__c
        ];
        Assert.areEqual(1, logs.size(), 'ログレコードが1件作成されること');
        Assert.areEqual('TriggerTestClass', logs[0].Class_Name__c);
        Assert.areEqual('triggerTestMethod', logs[0].Method_Name__c);
        Assert.areEqual('テスト用エラーメッセージ', logs[0].Message__c);
    }

    @isTest
    static void testTriggerWithMultipleEvents() {
        List<Error_Log_Event__e> events = new List<Error_Log_Event__e>{
            new Error_Log_Event__e(
                Class_Name__c = 'ClassA',
                Method_Name__c = 'methodA',
                Message__c = 'エラーA',
                Stack_Trace__c = 'StackA',
                User_Id__c = UserInfo.getUserId(),
                Occurred_At__c = System.now()
            ),
            new Error_Log_Event__e(
                Class_Name__c = 'ClassB',
                Method_Name__c = 'methodB',
                Message__c = 'エラーB',
                Stack_Trace__c = 'StackB',
                User_Id__c = UserInfo.getUserId(),
                Occurred_At__c = System.now()
            )
        };

        Test.startTest();
        List<Database.SaveResult> results = EventBus.publish(events);
        for (Database.SaveResult r : results) {
            Assert.isTrue(r.isSuccess(), 'イベントの発行に成功すること');
        }

        Test.getEventBus().deliver();
        Test.stopTest();

        List<Error_Log__c> logs = [SELECT Id FROM Error_Log__c];
        Assert.areEqual(2, logs.size(), 'ログレコードが2件作成されること');
    }
}
