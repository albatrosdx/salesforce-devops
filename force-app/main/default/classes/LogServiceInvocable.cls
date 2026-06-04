/**
 * フローからエラーログを記録するための InvocableMethod。
 * フロービルダーの「アクション」として呼び出せる。
 */
public without sharing class LogServiceInvocable {

    @InvocableMethod(
        label='エラーログを記録'
        description='プラットフォームイベントを発行してエラーログを非同期で永続化します'
        category='Error Logging'
    )
    public static void logError(List<LogRequest> requests) {
        List<Error_Log_Event__e> events = new List<Error_Log_Event__e>();

        for (LogRequest req : requests) {
            events.add(
                new Error_Log_Event__e(
                    Class_Name__c = req.className,
                    Method_Name__c = req.methodName,
                    Message__c = req.message,
                    Stack_Trace__c = req.stackTrace,
                    Record_Id__c = req.recordId,
                    User_Id__c = UserInfo.getUserId(),
                    Occurred_At__c = System.now()
                )
            );
        }

        List<Database.SaveResult> results = EventBus.publish(events);
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                System.debug(
                    LoggingLevel.ERROR,
                    'LogServiceInvocable: Error_Log_Event__e の発行に失敗しました。エラー: ' +
                        result.getErrors()
                );
            }
        }
    }

    public class LogRequest {
        @InvocableVariable(label='クラス名またはフロー名' required=true)
        public String className;

        @InvocableVariable(label='メソッド名またはフロー要素名' required=true)
        public String methodName;

        @InvocableVariable(label='エラーメッセージ' required=true)
        public String message;

        @InvocableVariable(label='スタックトレース' required=false)
        public String stackTrace;

        @InvocableVariable(label='レコードID' required=false)
        public String recordId;
    }
}
