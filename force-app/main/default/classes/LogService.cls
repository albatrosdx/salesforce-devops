/**
 * エラーログサービス。Apex コードから呼び出してプラットフォームイベントを発行する。
 * High Volume Platform Event のため、呼び出し元トランザクションがロールバックしても
 * イベントは発行され、ログレコードが永続化される。
 *
 * 使用例:
 *   try {
 *       // 処理
 *   } catch (Exception e) {
 *       LogService.error('MyClass', 'myMethod', e, record.Id);
 *   }
 */
public without sharing class LogService {

    public static void error(String className, String methodName, Exception e) {
        error(className, methodName, e, null);
    }

    public static void error(String className, String methodName, Exception e, Id recordId) {
        publish(className, methodName, e.getMessage(), e.getStackTraceString(), recordId);
    }

    private static void publish(
        String className,
        String methodName,
        String message,
        String stackTrace,
        Id recordId
    ) {
        Error_Log_Event__e event = new Error_Log_Event__e(
            Class_Name__c = className,
            Method_Name__c = methodName,
            Message__c = message,
            Stack_Trace__c = stackTrace,
            Record_Id__c = recordId != null ? String.valueOf(recordId) : null,
            User_Id__c = UserInfo.getUserId(),
            Occurred_At__c = System.now()
        );

        Database.SaveResult result = EventBus.publish(event);
        if (!result.isSuccess()) {
            System.debug(
                LoggingLevel.ERROR,
                'LogService: Error_Log_Event__e の発行に失敗しました。エラー: ' + result.getErrors()
            );
        }
    }
}
