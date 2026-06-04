/**
 * Error_Log_Event__e を受信し、Error_Log__c レコードを作成してから
 * Slack 通知を Queueable でエンキューする。
 *
 * High Volume Platform Event のため、呼び出し元トランザクションとは独立して非同期で実行される。
 */
trigger ErrorLogEventTrigger on Error_Log_Event__e(after insert) {
    List<Error_Log__c> logs = new List<Error_Log__c>();

    for (Error_Log_Event__e event : Trigger.new) {
        logs.add(
            new Error_Log__c(
                Class_Name__c = event.Class_Name__c,
                Method_Name__c = event.Method_Name__c,
                User__c = event.User_Id__c,
                Occurred_At__c = event.Occurred_At__c,
                Record_Id__c = event.Record_Id__c,
                Stack_Trace__c = event.Stack_Trace__c,
                Message__c = event.Message__c
            )
        );
    }

    if (logs.isEmpty()) {
        return;
    }

    insert logs;

    System.enqueueJob(new SlackNotificationQueueable(logs));
}
