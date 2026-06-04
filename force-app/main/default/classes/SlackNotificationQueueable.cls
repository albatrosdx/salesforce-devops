/**
 * Platform Event トリガーからエンキューされ、Slack へエラー通知を送る Queueable。
 * Error_Log_Setting__mdt.Default レコードに設定された Webhook URL へ POST する。
 */
public without sharing class SlackNotificationQueueable implements Queueable, Database.AllowsCallouts {

    private final List<Id> logIds;

    public SlackNotificationQueueable(List<Error_Log__c> logs) {
        this.logIds = new List<Id>();
        for (Error_Log__c log : logs) {
            if (log.Id != null) {
                this.logIds.add(log.Id);
            }
        }
    }

    public void execute(QueueableContext context) {
        Error_Log_Setting__mdt setting = Error_Log_Setting__mdt.getInstance('Default');
        if (setting == null || String.isBlank(setting.Slack_Webhook_URL__c)) {
            System.debug(
                LoggingLevel.WARN,
                'SlackNotificationQueueable: Error_Log_Setting__mdt.Default に Slack Webhook URL が未設定です。'
            );
            return;
        }

        List<Error_Log__c> logs = [
            SELECT
                Id,
                Name,
                Class_Name__c,
                Method_Name__c,
                User__r.Name,
                User__r.Username,
                Occurred_At__c,
                Record_Id__c,
                Stack_Trace__c,
                Message__c
            FROM Error_Log__c
            WHERE Id IN :logIds
        ];

        for (Error_Log__c log : logs) {
            try {
                sendToSlack(setting.Slack_Webhook_URL__c, log);
            } catch (Exception e) {
                System.debug(
                    LoggingLevel.ERROR,
                    'SlackNotificationQueueable: Slack 通知に失敗しました。ログID=' +
                        log.Id +
                        ' エラー: ' +
                        e.getMessage()
                );
            }
        }
    }

    private void sendToSlack(String webhookUrl, Error_Log__c log) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(webhookUrl);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(buildPayload(log));
        req.setTimeout(10000);

        HttpResponse res = new Http().send(req);
        if (res.getStatusCode() != 200) {
            System.debug(
                LoggingLevel.ERROR,
                'SlackNotificationQueueable: Slack が非200を返却しました。ログID=' +
                    log.Id +
                    ' ステータス=' +
                    res.getStatusCode()
            );
        }
    }

    @TestVisible
    private String buildPayload(Error_Log__c log) {
        String occurredAt = log.Occurred_At__c != null
            ? log.Occurred_At__c.format('yyyy-MM-dd HH:mm:ss', 'Asia/Tokyo')
            : '-';
        String userName = log.User__r != null
            ? log.User__r.Name + ' (' + log.User__r.Username + ')'
            : '-';

        List<Object> fields = new List<Object>{
            buildMrkdwnField('*クラス名*', log.Class_Name__c),
            buildMrkdwnField('*メソッド名*', log.Method_Name__c),
            buildMrkdwnField('*実行ユーザー*', userName),
            buildMrkdwnField('*発生日時（JST）*', occurredAt),
            buildMrkdwnField('*レコードID*', log.Record_Id__c)
        };

        Map<String, Object> payload = new Map<String, Object>{
            'text' => ':red_circle: *Salesforce エラー検出: ' + log.Name + '*',
            'blocks' => new List<Object>{
                new Map<String, Object>{
                    'type' => 'header',
                    'text' => new Map<String, Object>{
                        'type' => 'plain_text',
                        'text' => ':red_circle: Salesforce Error: ' + log.Name
                    }
                },
                new Map<String, Object>{ 'type' => 'section', 'fields' => fields },
                new Map<String, Object>{
                    'type' => 'section',
                    'text' => new Map<String, Object>{
                        'type' => 'mrkdwn',
                        'text' => '*エラーメッセージ*\n' + escapeSlack(log.Message__c)
                    }
                },
                new Map<String, Object>{
                    'type' => 'section',
                    'text' => new Map<String, Object>{
                        'type' => 'mrkdwn',
                        'text' => '*スタックトレース*\n```' + escapeSlack(log.Stack_Trace__c) + '```'
                    }
                },
                new Map<String, Object>{ 'type' => 'divider' }
            }
        };

        return JSON.serialize(payload);
    }

    private Map<String, Object> buildMrkdwnField(String title, String value) {
        return new Map<String, Object>{
            'type' => 'mrkdwn',
            'text' => title + '\n' + (String.isBlank(value) ? '-' : value)
        };
    }

    private String escapeSlack(String text) {
        if (String.isBlank(text)) {
            return '-';
        }
        // Slack mrkdwn の特殊文字をエスケープ。バックティックはコードブロック injection を防ぐために除去する。
        return text
            .replace('&', '&amp;')
            .replace('<', '&lt;')
            .replace('>', '&gt;')
            .replace('`', 'ˋ'); // backtick → modifier letter grave accent
    }
}
