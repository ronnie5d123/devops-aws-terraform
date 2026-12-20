data "aws_region" "current" {}

locals {
  alb_dimension          = split(":loadbalancer/", var.alb_arn)[1]
  target_group_dimension = split(":targetgroup/", var.target_group_arn)[1]

  dashboard_name = "${var.project_name}-${var.environment}-monitoring"
  alarm_names = {
    high_ec2_cpu              = "${var.project_name}-${var.environment}-high-ec2-cpu"
    unhealthy_alb_targets     = "${var.project_name}-${var.environment}-unhealthy-alb-targets"
    alb_5xx_errors            = "${var.project_name}-${var.environment}-alb-5xx-errors"
    target_5xx_errors         = "${var.project_name}-${var.environment}-target-5xx-errors"
    insufficient_asg_capacity = "${var.project_name}-${var.environment}-insufficient-asg-capacity"
  }
}

resource "aws_cloudwatch_metric_alarm" "high_ec2_cpu" {
  alarm_name          = local.alarm_names.high_ec2_cpu
  alarm_description   = "Average EC2 CPU utilization across the Auto Scaling group is at least 80%."
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  dimensions          = { AutoScalingGroupName = var.autoscaling_group_name }
  statistic           = "Average"
  period              = 300
  threshold           = 80
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  datapoints_to_alarm = 2
  treat_missing_data  = "notBreaching"
  alarm_actions       = [var.alarm_sns_topic_arn]
}

resource "aws_cloudwatch_metric_alarm" "unhealthy_alb_targets" {
  alarm_name        = local.alarm_names.unhealthy_alb_targets
  alarm_description = "At least one unhealthy target has been reported for two consecutive minutes."
  namespace         = "AWS/ApplicationELB"
  metric_name       = "UnHealthyHostCount"
  dimensions = {
    LoadBalancer = local.alb_dimension
    TargetGroup  = local.target_group_dimension
  }
  statistic           = "Minimum"
  period              = 60
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  treat_missing_data  = "notBreaching"
  alarm_actions       = [var.alarm_sns_topic_arn]
}

resource "aws_cloudwatch_metric_alarm" "alb_5xx_errors" {
  alarm_name          = local.alarm_names.alb_5xx_errors
  alarm_description   = "The ALB generated at least five 5XX responses in one five-minute period."
  namespace           = "AWS/ApplicationELB"
  metric_name         = "HTTPCode_ELB_5XX_Count"
  dimensions          = { LoadBalancer = local.alb_dimension }
  statistic           = "Sum"
  period              = 300
  threshold           = 5
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [var.alarm_sns_topic_arn]
}

resource "aws_cloudwatch_metric_alarm" "target_5xx_errors" {
  alarm_name        = local.alarm_names.target_5xx_errors
  alarm_description = "Targets generated at least five 5XX responses in one five-minute period."
  namespace         = "AWS/ApplicationELB"
  metric_name       = "HTTPCode_Target_5XX_Count"
  dimensions = {
    LoadBalancer = local.alb_dimension
    TargetGroup  = local.target_group_dimension
  }
  statistic           = "Sum"
  period              = 300
  threshold           = 5
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [var.alarm_sns_topic_arn]
}

resource "aws_cloudwatch_metric_alarm" "insufficient_asg_capacity" {
  alarm_name = local.alarm_names.insufficient_asg_capacity

  alarm_description = "The number of instances in service is below the configured minimum capacity."

  namespace   = "AWS/AutoScaling"
  metric_name = "GroupInServiceInstances"

  dimensions = {
    AutoScalingGroupName = var.autoscaling_group_name
  }

  statistic           = "Average"
  period              = 60
  threshold           = var.asg_min_capacity
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 2
  treat_missing_data  = "notBreaching"

  alarm_actions = [var.alarm_sns_topic_arn]
}

resource "aws_cloudwatch_dashboard" "app" {
  dashboard_name = local.dashboard_name

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          title  = "EC2 Average CPU Utilization"
          view   = "timeSeries"
          region = data.aws_region.current.region
          period = 300
          stat   = "Average"
          metrics = [
            ["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", var.autoscaling_group_name]
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          title  = "Auto Scaling Group Capacity"
          view   = "timeSeries"
          region = data.aws_region.current.region
          period = 60
          stat   = "Average"
          metrics = [
            ["AWS/AutoScaling", "GroupDesiredCapacity", "AutoScalingGroupName", var.autoscaling_group_name],
            ["AWS/AutoScaling", "GroupInServiceInstances", "AutoScalingGroupName", var.autoscaling_group_name],
            ["AWS/AutoScaling", "GroupPendingInstances", "AutoScalingGroupName", var.autoscaling_group_name],
            ["AWS/AutoScaling", "GroupTotalInstances", "AutoScalingGroupName", var.autoscaling_group_name]
          ]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6
        properties = {
          title  = "ALB Healthy and Unhealthy Targets"
          view   = "timeSeries"
          region = data.aws_region.current.region
          period = 60
          stat   = "Average"
          metrics = [
            ["AWS/ApplicationELB", "HealthyHostCount", "LoadBalancer", local.alb_dimension, "TargetGroup", local.target_group_dimension],
            ["AWS/ApplicationELB", "UnHealthyHostCount", "LoadBalancer", local.alb_dimension, "TargetGroup", local.target_group_dimension]
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6
        properties = {
          title  = "ALB and Target 5XX Errors"
          view   = "timeSeries"
          region = data.aws_region.current.region
          period = 300
          stat   = "Sum"
          metrics = [
            ["AWS/ApplicationELB", "HTTPCode_ELB_5XX_Count", "LoadBalancer", local.alb_dimension],
            ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", local.alb_dimension, "TargetGroup", local.target_group_dimension]
          ]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 12
        width  = 12
        height = 6
        properties = {
          title  = "ALB Request Count"
          view   = "timeSeries"
          region = data.aws_region.current.region
          period = 300
          stat   = "Sum"
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", local.alb_dimension]
          ]
        }
      },
      {
        type   = "alarm"
        x      = 12
        y      = 12
        width  = 12
        height = 6
        properties = {
          title = "Application Alarm Status"
          alarms = [
            aws_cloudwatch_metric_alarm.high_ec2_cpu.arn,
            aws_cloudwatch_metric_alarm.unhealthy_alb_targets.arn,
            aws_cloudwatch_metric_alarm.alb_5xx_errors.arn,
            aws_cloudwatch_metric_alarm.target_5xx_errors.arn,
            aws_cloudwatch_metric_alarm.insufficient_asg_capacity.arn
          ]
        }
      }
    ]
  })
}
