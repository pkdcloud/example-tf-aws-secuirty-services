data "aws_lambda_function" "datadog_forwarder" {
  function_name = local.workspace["datadog_forwarder_function_name"]
}

# Amazon EventBridge rule for GuardDuty findings
resource "aws_cloudwatch_event_rule" "guardduty_finding_rule" {
  name        = "guardduty-finding-rule"
  description = "Triggers on GuardDuty findings"

  event_pattern = jsonencode({
    "source" : ["aws.guardduty"],
    "detail-type" : ["GuardDuty Finding"]
  })
}

# Set the Datadog Forwarder Lambda function as the target for the EventBridge rule
resource "aws_cloudwatch_event_target" "datadog_forwarder_target" {
  rule      = aws_cloudwatch_event_rule.guardduty_finding_rule.name
  target_id = "DatadogForwarder"
  arn       = data.aws_lambda_function.datadog_forwarder.arn
}

# Grant EventBridge the permission to invoke the Datadog Forwarder Lambda function
resource "aws_lambda_permission" "allow_eventbridge_to_invoke_datadog_forwarder" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = data.aws_lambda_function.datadog_forwarder.arn
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.guardduty_finding_rule.arn
}
