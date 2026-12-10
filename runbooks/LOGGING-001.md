# LOGGING-001 - myaPay Centralized Logging Operations

Customer: myaPay
Status: Operational

## Architecture

Docker Containers
      |
      v
Grafana Alloy
      |
      v
Grafana Loki
      |
      v
Grafana

## Components

Log collector:

myapay-alloy

Log storage:

myapay-loki

Visualization and investigation:

myapay-grafana

## Loki Endpoint

Internal Docker URL:

http://loki:3100

Host URL:

http://127.0.0.1:3100

## Log Labels

Logs are enriched with labels including:

customer="myapay"
container="<container-name>"
service="<compose-service>"
platform="docker"

## Application Log Query

Use:

{customer="myapay", service=~"web|api"}
  != "Wget"
  != "/health"
  != "/metrics"

This removes routine monitoring and health-check noise .

## Error and Warning Query

Use:

{customer="myapay"} | detected_level=~"warn|error|fatal"

Note:

detected_level is structured metadata and must be filtered after the stream selector .

## Grafana Dashboard

Dashboard:

myaPay Operations

Logging panels:

myaPay Application Logs
myaPay Errors and Warnings

## Verification Performed

Centralized log collection was verified for:

- Nginx web service
- Flask API
- PostgreSQL database

A controlled PostgreSQL connection failure was generated and successfully located in Loki and Grafana .

## Status

Centralized logging is operational .
