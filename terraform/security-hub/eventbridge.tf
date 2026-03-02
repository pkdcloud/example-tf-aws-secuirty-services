data "aws_lambda_function" "datadog_forwarder" {
  function_name = local.workspace["datadog_forwarder_function_name"]
}

# Define an Amazon EventBridge rule for Security Hub findings
resource "aws_cloudwatch_event_rule" "security_hub_findings_rule" {
  name        = "security-hub-findings-rule"
  description = "Triggers on Security Hub findings"

  event_pattern = jsonencode({
    "source" : ["aws.securityhub"],
    "detail-type" : ["Security Hub Findings - Imported"]
  })
}

# Set the Datadog Forwarder Lambda function as the target for the EventBridge rule
resource "aws_cloudwatch_event_target" "datadog_forwarder_target" {
  rule      = aws_cloudwatch_event_rule.security_hub_findings_rule.name
  target_id = "DatadogForwarder"
  arn       = data.aws_lambda_function.datadog_forwarder.arn
}

# Grant EventBridge the permission to invoke the Datadog Forwarder Lambda function
resource "aws_lambda_permission" "allow_eventbridge_to_invoke_datadog_forwarder" {
  statement_id  = "SecurityHub_AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = data.aws_lambda_function.datadog_forwarder.arn
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.security_hub_findings_rule.arn
}
