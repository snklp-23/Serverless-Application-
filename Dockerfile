FROM python:3.12-slim

WORKDIR /app

RUN pip3 install boto3 --no-cache-dir

COPY remediation.py .

CMD ["python" , "remediation.py"] 

