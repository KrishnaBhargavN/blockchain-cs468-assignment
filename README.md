# Blockchain CS468 Assignment

This repository contains the Ethereum implementation for Task 8: **Rotating Leader Approval System**.

## Team Details

Group: **8**

| Name | Roll Number |
| --- | --- |
| Apoorva Agrawal | 221EC207 |
| Srivatsan Suresh | 221CS251 |
| Krishna Bhargav N | 221CS228 |
| Himaneesh Y | 221CS264 |

## Task Summary

Build a treasury contract where:

- a fixed member list is maintained,
- one member becomes the leader each day in rotating order,
- any member can propose a transaction,
- **leader must approve first**,
- other approvals are accepted only after leader approval,
- `transactionExecuted` is emitted only when all members have approved in the required order.

## Implementation

- Contract: `contracts/RotatingLeaderApprovalSystem.sol`
- Solidity version: `^0.8.24`
- Documentation style: NatSpec comments included throughout the contract.

### Key Contract Behavior

- Leader rotation is computed from deployment day (`rotationStartDay`) and member order.
- Non-leader approval before leader approval is rejected with:
  - `Current leader must approve first`
- Each member can approve only once per proposal.
- After full approvals (`approvalCount == totalMembers`), execution is triggered automatically.

## Architecture Diagram

```mermaid
flowchart LR
	A[Group Members] -->|proposeTransaction| B[RotatingLeaderApprovalSystem]
	A -->|approveTransaction| B
	B --> C[Proposal Storage]
	B --> D[Leader Rotation Logic<br/>current day leader]
	D -->|leader-first check| B
	B --> E[Approval Tracker<br/>one vote per member]
	E -->|all members approved| F[Execution Step]
	F -->|value + calldata| G[Recipient EOA/Contract]
	F --> H[transactionExecuted Event]
```

## How To Run (Remix + Local Geth)

### 1) Start local Geth node

Start a local development chain and unlock test accounts.

Example (adjust for your setup):

```powershell
geth --http --http.api eth,web3,net,personal,miner --allow-insecure-unlock --dev
```

### 2) Open and compile in Remix

1. Open Remix IDE.
2. Create/open `contracts/RotatingLeaderApprovalSystem.sol`.
3. Compile with Solidity compiler `0.8.24` (or compatible `0.8.x`).

### 3) Deploy using Web3 Provider

1. In Remix, go to **Deploy & Run Transactions**.
2. Set Environment to **Web3 Provider** and connect to local Geth RPC.
3. Deploy with constructor input: array of member addresses in desired rotation order.

Example constructor argument:

```text
["0xMember1...", "0xMember2...", "0xMember3..."]
```

### 4) Demonstrate required flow

Use at least 3 member accounts.

1. Deposit ETH into contract (send value to contract address).
2. Call `proposeTransaction(to, value, data, description)` from any member.
3. Try `approveTransaction(proposalId)` from a non-leader account first.
	- Expected: revert (`Current leader must approve first`).
4. Call `approveTransaction(proposalId)` from `getCurrentLeader()` account.
	- Expected: success and `TransactionApproved(..., isLeaderApproval=true, ...)`.
5. Call approvals from remaining members.
6. On final approval, contract auto-executes and emits `transactionExecuted`.