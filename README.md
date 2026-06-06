# RIAS - Real-Time Incident Alert System

![AWS](https://img.shields.io/badge/AWS-Serverless-FF9900?style=flat-square&logo=amazon-aws)
![Python](https://img.shields.io/badge/Python-3.12-3776AB?style=flat-square&logo=python)
![Docker](https://img.shields.io/badge/Docker-Enabled-2496ED?style=flat-square&logo=docker)
![Status](https://img.shields.io/badge/Status-Completed-success?style=flat-square)

**Author:** Sankalp Kumar  
**Date:** March 22, 2026  
**Domain:** [incidents.thinknew.fun](https://incidents.thinknew.fun)  
**Region:** us-east-1 (N. Virginia)  

## 📖 Project Agenda & Objectives

### What We Built
We designed and deployed a production-grade **Real-Time Incident Alert System** on AWS using a fully serverless and containerized architecture. The system allows any application, monitoring tool, or user to report incidents via a REST API. Based on severity, the system automatically saves to a database, routes events, sends alerts, and triggers auto-remediation — all without managing a single server.

### Why This Project
This project covers every major AWS serverless service in a real-world context. Companies like Zomato, Razorpay, and CRED run systems exactly like this in production. It demonstrates:
- Event-driven architecture using **EventBridge**
- Serverless compute using **Lambda**
- NoSQL storage using **DynamoDB**
- API management using **API Gateway**
- Asynchronous messaging using **SQS FIFO**
- Multi-channel notifications using **SNS**
- Containerized auto-remediation using **Docker and ECS Fargate**
- Frontend hosting using **S3, CloudFront, ACM, and Route53**

## 🏗️ Architecture Overview

The system follows a 3-tier serverless architecture:

| Tier | Services Used | Purpose |
|------|--------------|---------|
| **1 — Presentation** | S3 + CloudFront + ACM + Route53 | Frontend dashboard at `incidents.thinknew.fun` with TLS |
| **2 — Logic** | API Gateway + Lambda + EventBridge + SNS | REST API, business logic, event routing, notifications |
| **3 — Data** | DynamoDB + SQS FIFO + ECS Fargate | Storage, reliable queuing, containerized auto-remediation |

## 🚀 Data Flow

### CRITICAL Incident Flow
1. User submits POST request to API Gateway with JSON body containing `title`, `severity: CRITICAL`, `source`, `description`.
2. API Gateway invokes `incident-processor` Lambda with the full HTTP request.
3. Lambda parses event, validates fields, generates UUID `incidentId`, builds incident object (`status: OPEN`).
4. Lambda saves the incident to DynamoDB.
5. Lambda publishes event to EventBridge `incident-bus`.
6. Lambda sends direct SNS alert for immediate notification.
7. Lambda queues the incident in `incident-alert-queue.fifo` SQS.
8. EventBridge `critical-incidnet-rule` matches the event and routes to two targets:
   - **Target 1:** SNS topic `incident-alert` (second email).
   - **Target 2:** ECS task `incident-remidation-task` spins up Fargate container with incident details.
9. SQS consumer Lambda polls the queue and sends a third SNS alert.
10. ECS Fargate container runs `remediation.py` — acknowledges incident, runs health checks, updates to `RESOLVED`, sends auto-remediation email, and container exits with code `0`.

### LOW Incident Flow
1. POST request with `severity: LOW`.
2. API Gateway triggers Lambda.
3. Lambda saves to DynamoDB.
4. Lambda publishes to EventBridge.
5. Message queued to SQS for processing.
6. LOW incidents are saved and tracked but generate no alerts — by design.

## ⚙️ Service Configuration Reference

### DynamoDB
- **Table name:** `incidents`
- **Partition key:** `incidentId` (String)
- **Capacity mode:** On-demand
- **GSI:** `severity-index` on severity (String)

### Lambda Functions
- **Runtime:** Python 3.12
- **incident-processor:** Triggered by API Gateway POST `/incident`
- **incident-alert-consumer:** Triggered by SQS `incident-alert-queue.fifo`

### API Gateway
- **API type:** REST API
- **Integration:** Lambda Proxy Integration

### EventBridge
- **Bus name:** `incident-bus`
- **Rule name:** `critical-incidnet-rule`
- **Target 1:** SNS topic `incident-alert`
- **Target 2:** ECS task `incident-remidation-task`

### SQS
- **Queue name:** `incident-alert-queue.fifo`
- **Type:** FIFO (Content deduplication enabled)
- **DLQ:** `incident-alerts-dlq.fifo`

### ECS Fargate
- **Task definition:** `incident-remidation-task`
- **Docker image:** `docker.io/snklp/incident-remediation:latest`

### Frontend Infrastructure
- **S3 bucket:** `incident-management-bucket`
- **CloudFront:** Distribution pointing to S3 website endpoint
- **Domain:** `incidents.thinknew.fun`

## 🛠️ Errors Encountered & Fixes

1. **DynamoDB Region Mismatch:** `ResourceNotFoundException` due to Lambda and DynamoDB being in different regions. *Fixed by unifying all services to `us-east-1`.*
2. **Missing Body in API Gateway:** `KeyError: 'body'` because Lambda Proxy Integration was disabled. *Fixed by enabling Proxy Integration.*
3. **Missing Content-Type Header:** API Gateway failed to parse the JSON body. *Fixed by adding `Content-Type: application/json` in the request.*
4. **Python SyntaxError:** Indentation error caused by pasting multi-line f-strings in Lambda console. *Fixed by using single-line strings with `\n`.*
5. **Docker Build Failure:** Dockerfile COPY filename mismatch (`incident-remediation.py` instead of `remediation.py`). *Fixed Dockerfile and rebuilt.*
6. **ECS Container Exit Code 2:** Old cached Docker image pulled. *Fixed by pushing updated image to DockerHub and creating a new task definition revision.*
7. **EventBridge Could Not Trigger ECS:** IAM Trust relationship lacked `events.amazonaws.com`. *Added it to the EcsTaskRole trust policy.*
8. **CloudFront 403 Error:** S3 Block Public Access was enabled. *Disabled block public access and allowed `s3:GetObject` in bucket policy.*
9. **CNAME at Apex Not Permitted:** Tried CNAME on root domain. *Fixed by using a subdomain `incidents.thinknew.fun`.*
10. **SQS Queue URL Mismatch:** Typo in the SQS URL (added an 's'). *Copied the exact URL from the console.*

## 🔮 What's Next — Improvements

- **API Improvements:** Add `GET /incidents` and `PATCH /incidents/{id}`, plus API keys and JWT auth.
- **Observability:** Set up CloudWatch Alarms for error rates > 5%, enable X-Ray tracing, create CloudWatch Dashboard.
- **Infrastructure as Code (IaC):** Migrate to AWS SAM or CDK. Add GitHub Actions CI/CD.
- **Frontend Improvements:** Add real-time WebSocket updates and Cognito authentication.

---
*Built by Sankalp Kumar | March 22, 2026 | AWS Serverless Project*
