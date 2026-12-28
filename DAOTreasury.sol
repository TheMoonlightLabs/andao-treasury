// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

interface IANDAOToken {
    function getPriorVotes(address account, uint256 blockNumber) external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
}

/**
 * @title DAOTreasury
 * @dev On-chain Timelocked Governance Treasury.
 * Checkpoint-verified snapshot voting prevents flash double-voting.
 * CEI + reentrancy lock safeguards treasury execution.
 */
contract DAOTreasury {
    IANDAOToken public immutable token;
    uint256 public immutable votingPeriod; // in seconds
    uint256 public immutable timelockDelay; // in seconds
    uint256 public immutable quorumVotes; // minimum FOR votes required
    
    uint256 private _locked;
    modifier nonReentrant() {
        require(_locked == 0, "REENTRANCY_GUARD");
        _locked = 1;
        _;
        _locked = 0;
    }

    struct Proposal {
        uint256 id;
        address proposer;
        address target;
        uint256 value;
        bytes callData;
        string description;
        uint256 snapshotBlock;
        uint256 startTime;
        uint256 endTime;
        uint256 eta;
        uint256 forVotes;
        uint256 againstVotes;
        bool executed;
        bool canceled;
        mapping(address => bool) hasVoted;
    }

    uint256 public proposalCount;
    mapping(uint256 => Proposal) private proposals;

    event ProposalCreated(uint256 indexed id, address indexed proposer, address indexed target, uint256 value, string description, uint256 snapshotBlock, uint256 endTime);
    event VoteCast(address indexed voter, uint256 indexed proposalId, bool support, uint256 weight);
    event ProposalExecuted(uint256 indexed id, address indexed target, uint256 value);
    event ProposalCanceled(uint256 indexed id);
    event FundsReceived(address indexed sender, uint256 amount);

    constructor(address _token, uint256 _votingPeriod, uint256 _timelockDelay, uint256 _quorumVotes) {
        token = IANDAOToken(_token);
        votingPeriod = _votingPeriod;
        timelockDelay = _timelockDelay;
        quorumVotes = _quorumVotes;
    }

    receive() external payable {
        emit FundsReceived(msg.sender, msg.value);
    }

    function createProposal(address target, uint256 value, bytes calldata callData, string calldata description) external returns (uint256) {
        require(token.balanceOf(msg.sender) > 0, "DAOTreasury: proposer must hold tokens");
        require(target != address(0), "DAOTreasury: invalid target");

        proposalCount++;
        uint256 proposalId = proposalCount;
        Proposal storage p = proposals[proposalId];
        p.id = proposalId;
        p.proposer = msg.sender;
        p.target = target;
        p.value = value;
        p.callData = callData;
        p.description = description;
        p.snapshotBlock = block.number - 1;
        p.startTime = block.timestamp;
        p.endTime = block.timestamp + votingPeriod;

        emit ProposalCreated(proposalId, msg.sender, target, value, description, p.snapshotBlock, p.endTime);
        return proposalId;
    }

    function castVote(uint256 proposalId, bool support) external {
        Proposal storage p = proposals[proposalId];
        require(block.timestamp <= p.endTime, "DAOTreasury: voting closed");
        require(!p.hasVoted[msg.sender], "DAOTreasury: already voted");

        uint256 weight = token.getPriorVotes(msg.sender, p.snapshotBlock);
        require(weight > 0, "DAOTreasury: zero voting power at snapshot");

        p.hasVoted[msg.sender] = true;
        if (support) {
            p.forVotes += weight;
        } else {
            p.againstVotes += weight;
        }

        emit VoteCast(msg.sender, proposalId, support, weight);
    }

    function queueProposal(uint256 proposalId) external {
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "DAOTreasury: already executed");
        require(!p.canceled, "DAOTreasury: canceled");
        require(block.timestamp > p.endTime, "DAOTreasury: voting still active");
        require(p.forVotes > p.againstVotes, "DAOTreasury: vote failed");
        require(p.forVotes >= quorumVotes, "DAOTreasury: quorum not reached");
        require(p.eta == 0, "DAOTreasury: already queued");

        p.eta = block.timestamp + timelockDelay;
    }

    function executeProposal(uint256 proposalId) external nonReentrant {
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "DAOTreasury: already executed");
        require(!p.canceled, "DAOTreasury: canceled");
        require(p.eta > 0, "DAOTreasury: not queued");
        require(block.timestamp >= p.eta, "DAOTreasury: timelock pending");
        require(address(this).balance >= p.value, "DAOTreasury: insufficient treasury balance");

        p.executed = true;

        (bool success, ) = p.target.call{value: p.value}(p.callData);
        require(success, "DAOTreasury: execution call failed");

        emit ProposalExecuted(proposalId, p.target, p.value);
    }

    function getProposal(uint256 proposalId) external view returns (
        address proposer,
        address target,
        uint256 value,
        string memory description,
        uint256 snapshotBlock,
        uint256 startTime,
        uint256 endTime,
        uint256 eta,
        uint256 forVotes,
        uint256 againstVotes,
        bool executed,
        bool canceled
    ) {
        Proposal storage p = proposals[proposalId];
        return (
            p.proposer,
            p.target,
            p.value,
            p.description,
            p.snapshotBlock,
            p.startTime,
            p.endTime,
            p.eta,
            p.forVotes,
            p.againstVotes,
            p.executed,
            p.canceled
        );
    }

    function hasVoted(uint256 proposalId, address voter) external view returns (bool) {
        return proposals[proposalId].hasVoted[voter];
    }
}
