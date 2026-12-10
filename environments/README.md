# myaPay Deployment Environments

myaPay uses a controlled five-environment promotion model:

DEV -> INT -> QA -> PREPROD -> PROD

## DEV

Purpose: Rapid development and initial automated validation .

Changes may be deployed frequently. Failures here should not affect customer-facing services .

## INT

Purpose: Integration testing .

Application components, database connectivity, configuration, and supporting services are tested together .

Promotion requirement:

A release must successfully pass DEV validation before entering INT .

## QA

Purpose: Functional and regression testing .

This environment is used to verify expected application behaviour and confirm that existing functionality has not been broken .

Promotion requirement:

A release must successfully pass integration testing before entering QA .

## PREPROD

Purpose: Final production-like validation .

Configuration should resemble PROD as closely as practical while remaining isolated from the real production service .

Promotion requirement:

A release must pass QA and be considered release-ready .

## PROD

Purpose: Customer-facing production service .

Only approved and validated releases should reach this environment .

Promotion requirement:

DEV -> INT -> QA -> PREPROD must all succeed before production deployment .

## CI/CD Goal

CI/CD pipelines will progressively automate validation and promotion between these environments .

Production deployment will eventually require an explicit release approval or controlled promotion action .
