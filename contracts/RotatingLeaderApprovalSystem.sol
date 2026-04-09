// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title RotatingLeaderApprovalSystem
 * @notice Treasury-style contract where a daily rotating leader must approve first.
 * @dev The leader rotates every UTC day in the order of the member list.
 */
contract RotatingLeaderApprovalSystem {
    /**
     * @notice Transaction proposal tracked by the treasury.
     * @param proposer Member who created the proposal.
     * @param to Recipient address for value/data execution.
     * @param value Ether amount to send during execution.
     * @param data Calldata payload sent to `to`.
     * @param description Human-readable proposal details.
     * @param createdAt Unix timestamp when proposal was created.
     * @param leaderApproved Whether the leader-first rule has been satisfied.
     * @param leaderApprover Leader who approved first.
     * @param approvalCount Number of unique member approvals.
     * @param executed Whether the proposal has already been executed.
     */
    struct TransactionProposal {
        address proposer;
        address payable to;
        uint256 value;
        bytes data;
        string description;
        uint256 createdAt;
        bool leaderApproved;
        address leaderApprover;
        uint256 approvalCount;
        bool executed;
    }

    /// @notice Ordered list of members used for leader rotation.
    address[] private members;

    /// @notice Fast lookup to verify if an address is a member.
    mapping(address => bool) public isMember;

    /// @notice UTC day number when rotation started (set in constructor).
    uint256 public immutable rotationStartDay;

    /// @notice Total number of proposals created so far.
    uint256 public proposalCount;

    /// @dev proposalId => proposal payload.
    mapping(uint256 => TransactionProposal) private proposals;

    /// @dev proposalId => approver => true if already approved.
    mapping(uint256 => mapping(address => bool)) public hasApproved;

    /// @notice Emitted whenever funds are deposited into the contract.
    event FundsDeposited(address indexed sender, uint256 amount, uint256 newBalance);

    /// @notice Emitted when a member creates a proposal.
    event TransactionProposed(
        uint256 indexed proposalId,
        address indexed proposer,
        address indexed to,
        uint256 value,
        string description
    );

    /// @notice Emitted when a member approves a proposal.
    event TransactionApproved(
        uint256 indexed proposalId,
        address indexed approver,
        bool isLeaderApproval,
        uint256 approvalCount,
        uint256 totalMembers
    );

    /// @notice Emitted only after leader-first rule and full approvals are satisfied.
    event transactionExecuted(
        uint256 indexed proposalId,
        address indexed triggeredBy,
        address indexed to,
        uint256 value
    );

    /// @dev Restricts function calls to registered members only.
    modifier onlyMember() {
        require(isMember[msg.sender], "Only members can call this");
        _;
    }

    /**
     * @notice Deploys the treasury and sets the initial member rotation order.
     * @param initialMembers List of unique non-zero member addresses.
     */
    constructor(address[] memory initialMembers) payable {
        require(initialMembers.length > 1, "At least two members required");

        rotationStartDay = _dayNumber(block.timestamp);

        for (uint256 i = 0; i < initialMembers.length; i++) {
            address member = initialMembers[i];
            require(member != address(0), "Zero address not allowed");
            require(!isMember[member], "Duplicate member");

            isMember[member] = true;
            members.push(member);
        }
    }

    /**
     * @notice Accepts ETH deposits into the treasury.
     */
    receive() external payable {
        emit FundsDeposited(msg.sender, msg.value, address(this).balance);
    }

    /**
     * @notice Returns the full ordered member list.
     */
    function getMembers() external view returns (address[] memory) {
        return members;
    }

    /**
     * @notice Returns the current leader for the present UTC day.
     */
    function getCurrentLeader() public view returns (address) {
        return getLeaderForDay(_dayNumber(block.timestamp));
    }

    /**
     * @notice Returns the rotating leader for a specific UTC day number.
     * @param dayNumber UTC day number (timestamp / 1 days).
     */
    function getLeaderForDay(uint256 dayNumber) public view returns (address) {
        require(dayNumber >= rotationStartDay, "Day before rotation start");

        uint256 offset = dayNumber - rotationStartDay;
        return members[offset % members.length];
    }

    /**
     * @notice Allows any member to create a transaction proposal.
     * @param to Recipient for call execution.
     * @param value ETH amount to transfer.
     * @param data Calldata to execute on recipient.
     * @param description Human-readable text for auditing.
     * @return proposalId Newly created proposal identifier.
     */
    function proposeTransaction(
        address payable to,
        uint256 value,
        bytes calldata data,
        string calldata description
    ) external onlyMember returns (uint256 proposalId) {
        require(to != address(0), "Recipient cannot be zero address");

        proposalId = proposalCount;
        proposalCount += 1;

        TransactionProposal storage proposal = proposals[proposalId];
        proposal.proposer = msg.sender;
        proposal.to = to;
        proposal.value = value;
        proposal.data = data;
        proposal.description = description;
        proposal.createdAt = block.timestamp;

        emit TransactionProposed(proposalId, msg.sender, to, value, description);
    }

    /**
     * @notice Approves a proposal following strict leader-first ordering.
     * @dev If leader has not approved yet, only current leader can approve.
     * @param proposalId Target proposal ID.
     */
    function approveTransaction(uint256 proposalId) external onlyMember {
        require(proposalId < proposalCount, "Invalid proposal ID");

        TransactionProposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Proposal already executed");
        require(!hasApproved[proposalId][msg.sender], "Member already approved");

        bool isLeaderApproval = false;

        if (!proposal.leaderApproved) {
            address currentLeader = getCurrentLeader();
            require(msg.sender == currentLeader, "Current leader must approve first");

            proposal.leaderApproved = true;
            proposal.leaderApprover = msg.sender;
            isLeaderApproval = true;
        }

        hasApproved[proposalId][msg.sender] = true;
        proposal.approvalCount += 1;

        emit TransactionApproved(
            proposalId,
            msg.sender,
            isLeaderApproval,
            proposal.approvalCount,
            members.length
        );

        if (proposal.approvalCount == members.length) {
            _executeTransaction(proposalId, proposal);
        }
    }

    /**
     * @notice Returns proposal details for inspection in Remix/UI.
     * @param proposalId Target proposal ID.
     */
    function getProposal(
        uint256 proposalId
    )
        external
        view
        returns (
            address proposer,
            address to,
            uint256 value,
            bytes memory data,
            string memory description,
            uint256 createdAt,
            bool leaderApproved,
            address leaderApprover,
            uint256 approvalCount,
            bool executed
        )
    {
        require(proposalId < proposalCount, "Invalid proposal ID");

        TransactionProposal storage proposal = proposals[proposalId];

        return (
            proposal.proposer,
            proposal.to,
            proposal.value,
            proposal.data,
            proposal.description,
            proposal.createdAt,
            proposal.leaderApproved,
            proposal.leaderApprover,
            proposal.approvalCount,
            proposal.executed
        );
    }

    /**
     * @notice Internal execution path triggered only after complete approvals.
     * @param proposalId Target proposal ID.
     * @param proposal Storage pointer to the proposal.
     */
    function _executeTransaction(uint256 proposalId, TransactionProposal storage proposal) internal {
        require(proposal.leaderApproved, "Leader approval missing");
        require(address(this).balance >= proposal.value, "Insufficient treasury balance");

        proposal.executed = true;

        (bool ok, ) = proposal.to.call{value: proposal.value}(proposal.data);
        require(ok, "Transaction execution failed");

        emit transactionExecuted(proposalId, msg.sender, proposal.to, proposal.value);
    }

    /**
     * @notice Converts timestamp to UTC day number.
     * @param timestamp Unix time in seconds.
     */
    function _dayNumber(uint256 timestamp) private pure returns (uint256) {
        return timestamp / 1 days;
    }
}
