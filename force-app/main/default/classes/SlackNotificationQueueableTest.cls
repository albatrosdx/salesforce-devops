@isTest
private class SlackNotificationQueueableTest {

    private class SlackSuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            Assert.areEqual('POST', req.getMethod(), 'POST メソッドで送信すること');
            Assert.isTrue(req.getBody().contains('red_circle'), 'Slack ペイロードにアイコンが含まれること');

            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('ok');
            return res;
        }
    }

    private class SlackFailMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('Internal Server Error');
            return res;
        }
    }

    @isTest
    static void testSlackNotificationSuccess() {
        Error_Log__c log = createLog();

        Test.setMock(HttpCalloutMock.class, new SlackSuccessMock());

        Test.startTest();
        System.enqueueJob(new SlackNotificationQueueable(new List<Error_Log__c>{ log }));
        Test.stopTest();
        // 例外が発生せず正常完了することを確認
    }

    @isTest
    static void testSlackNotificationServerError() {
        Error_Log__c log = createLog();

        Test.setMock(HttpCalloutMock.class, new SlackFailMock());

        Test.startTest();
        // 500 エラーでも Queueable が例外を投げず正常終了すること
        System.enqueueJob(new SlackNotificationQueueable(new List<Error_Log__c>{ log }));
        Test.stopTest();
    }

    @isTest
    static void testBuildPayloadContent() {
        Error_Log__c log = new Error_Log__c(
            Class_Name__c = 'PayloadTestClass',
            Method_Name__c = 'payloadTestMethod',
            Message__c = 'テスト <エラー> & "問題"',
            Stack_Trace__c = 'Class.PayloadTestClass.payloadTestMethod: line 1, column 1',
            Occurred_At__c = System.now()
        );
        insert log;
        log = [
            SELECT Id, Name, Class_Name__c, Method_Name__c, User__r.Name, User__r.Username,
                   Occurred_At__c, Record_Id__c, Stack_Trace__c, Message__c
            FROM Error_Log__c
            WHERE Id = :log.Id
        ];

        SlackNotificationQueueable queueable = new SlackNotificationQueueable(
            new List<Error_Log__c>{ log }
        );
        String payload = queueable.buildPayload(log);

        Assert.isNotNull(payload, 'ペイロードが null でないこと');
        Assert.isTrue(payload.contains('PayloadTestClass'), 'クラス名が含まれること');
        Assert.isTrue(payload.contains('payloadTestMethod'), 'メソッド名が含まれること');
        Assert.isTrue(payload.contains('&lt;'), 'HTML エスケープが適用されること');
        Assert.isFalse(payload.contains('<エラー>'), '未エスケープの山括弧が含まれないこと');
    }

    @isTest
    static void testNoWebhookUrlConfigured() {
        // Custom Metadata の Default レコードに URL が未設定の場合、例外が発生しないこと
        Error_Log__c log = createLog();

        Test.startTest();
        // URL が設定されていなければ Queueable は早期 return するだけ
        System.enqueueJob(new SlackNotificationQueueable(new List<Error_Log__c>{ log }));
        Test.stopTest();
    }

    private static Error_Log__c createLog() {
        Error_Log__c log = new Error_Log__c(
            Class_Name__c = 'TestClass',
            Method_Name__c = 'testMethod',
            Message__c = 'テストエラーメッセージ',
            Stack_Trace__c = 'Class.TestClass.testMethod: line 42, column 1',
            User__c = UserInfo.getUserId(),
            Occurred_At__c = System.now()
        );
        insert log;
        return log;
    }
}
