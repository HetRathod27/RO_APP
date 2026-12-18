CREATE TABLE mutation_keys (
 business_id TEXT NOT NULL, operation TEXT NOT NULL, request_id TEXT NOT NULL,
 created_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY (business_id,operation,request_id)
);
