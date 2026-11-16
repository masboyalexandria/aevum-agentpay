# AgentPay — reproducible build & test environment for judges.
#
#   docker build -t agentpay .
#   docker run --rm agentpay            # compiles and runs the full test suite
#
# Uses the official Foundry image; no other tooling is required.
FROM ghcr.io/foundry-rs/foundry:v1.9.0

WORKDIR /app
COPY . .

# Compile the contracts and run the complete test suite.
CMD ["sh", "-c", "forge build && forge test -vv"]
