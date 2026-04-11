# Blockchain CS468 Assignment

Ethereum Task 8: Rotating Leader Approval System

## Team Details

Group: 8

| Name | Roll Number |
| --- | --- |
| Apoorva Agrawal | 221EC207 |
| Srivatsan Suresh | 221CS251 |
| Krishna Bhargav N | 221CS228 |
| Himaneesh Y | 221CS264 |

## Objective

Implement a treasury smart contract where:

- a fixed member list is maintained,
- leader rotates daily in member order,
- any member can propose a transaction,
- current leader must approve first,
- non-leader approvals are rejected before leader approval,
- `transactionExecuted` is emitted only after complete valid approvals.

## Smart Contract

- Source file: [contracts/RotatingLeaderApprovalSystem.sol](contracts/RotatingLeaderApprovalSystem.sol)
- Solidity version: `^0.8.24`
- NatSpec comments included in the contract.

## Architecture Diagram

```mermaid
flowchart LR
		A[Members] -->|proposeTransaction| B[RotatingLeaderApprovalSystem]
		A -->|approveTransaction| B
		B --> C[Proposal Storage]
		B --> D[Leader Rotation by Day]
		D -->|leader approval required first| B
		B --> E[Approval Tracker]
		E -->|all members approved| F[Execute Transaction]
		F --> G[Recipient]
		F --> H[transactionExecuted Event]
```

## Environment

- Local Ethereum node: Geth (`--dev` mode)
- IDE: Remix
- Wallet/signer: MetaMask

## Execution Procedure

### 1) Start local Geth node

```bash
pkill -f geth
geth --datadir ./local-geth --http --http.addr 127.0.0.1 --http.port 8545 --http.vhosts "*" --http.corsdomain "*" --http.api "eth,net,web3,txpool,miner,admin,debug" --dev --dev.period 1
```

### 2) Connect to node

```bash
geth attach http://127.0.0.1:8545
```

Validation:

```javascript
eth.chainId    // 1337
eth.accounts
```

### 3) Configure MetaMask

Add local network:

- RPC URL: `http://127.0.0.1:8545`
- Chain ID: `1337`
- Currency symbol: `ETH`

Create/use 3 MetaMask accounts for contract members.

### 4) Fund member accounts from Geth

In Geth console:

```javascript
funder = eth.accounts[0]
MM1 = "0xYOUR_MEMBER_1"
MM2 = "0xYOUR_MEMBER_2"
MM3 = "0xYOUR_MEMBER_3"

eth.sendTransaction({from:funder,to:MM1,value:"0x4563918244F40000"})
eth.sendTransaction({from:funder,to:MM2,value:"0x4563918244F40000"})
eth.sendTransaction({from:funder,to:MM3,value:"0x4563918244F40000"})

admin.sleepBlocks(2)
eth.getBalance(MM1)
eth.getBalance(MM2)
eth.getBalance(MM3)
```

### 5) Deploy contract in Remix

1. Compile [contracts/RotatingLeaderApprovalSystem.sol](contracts/RotatingLeaderApprovalSystem.sol) with Solidity `0.8.24`.
2. In Deploy & Run, choose **Injected Provider - MetaMask**.
3. Deploy using constructor input `[MM1, MM2, MM3]`.
4. Verify member list using `getMembers()`.

### 6) Demonstrate required behavior

Set top Remix `Value` field to `0` for `proposeTransaction` and `approveTransaction` calls.

1. Fund the treasury contract address with ETH.
2. Create proposal using `proposeTransaction(to, value, data, description)`.
3. Call `getCurrentLeader()`.
4. Attempt approval from non-leader first (expected revert).
5. Approve from leader (expected success).
6. Approve from remaining members.
7. Verify `transactionExecuted` on final approval.

## Repository Structure

```text
.
|- contracts/
|  |- RotatingLeaderApprovalSystem.sol
|- inst.txt
|- topic.txt
|- README.md
|- readme.txt
```