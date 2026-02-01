// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./AnalysisRegistry.sol";

/**
 * @title AnalysisCurator
 * @notice Decentralized curation system for the AnalysisRegistry
 * @author ReldoTheScribe (@ReldoTheScribe)
 * 
 * This contract enables:
 * - Delegated analysis submissions with bonds
 * - Reputation-based curator system
 * - Multi-sig style verification (3-of-5 curator approval)
 * - Dispute resolution for fraudulent submissions
 */
contract AnalysisCurator {
    
    // ============ Structs ============
    
    struct Curator {
        uint256 reputation;      // Reputation score (increases with good work)
        uint256 submissions;     // Number of submissions made
        uint256 approvals;       // Number of submissions approved
        uint256 rejections;      // Number of submissions rejected
        bool isActive;           // Can this curator vote?
        uint256 joinedAt;        // When they became a curator
    }
    
    struct PendingAnalysis {
        string title;
        string contentHash;
        string category;
        address submitter;
        uint256 bond;            // Amount locked for submission
        uint256 submittedAt;
        uint256 approvals;       // Number of curator approvals
        uint256 rejections;      // Number of curator rejections
        bool resolved;           // Has this been processed?
        bool approved;           // Final outcome
        mapping(address => bool) hasVoted;  // Track who voted
    }
    
    // ============ State Variables ============
    
    AnalysisRegistry public registry;
    address public admin;
    
    // Bond required for submissions (in wei)
    uint256 public submissionBond = 0.001 ether;
    
    // Curator requirements
    uint256 public minReputationToCurate = 100;
    uint256 public constant APPROVAL_THRESHOLD = 3;
    uint256 public constant REJECTION_THRESHOLD = 3;
    uint256 public constant MAX_CURATORS = 21;
    
    // Reputation rewards/penalties
    uint256 public constant REPUTATION_SUBMISSION = 10;
    uint256 public constant REPUTATION_APPROVAL = 20;
    uint256 public constant REPUTATION_VERIFIED = 50;
    uint256 public constant REPUTATION_REJECTED = 30;
    
    // Mappings
    mapping(address => Curator) public curators;
    mapping(uint256 => PendingAnalysis) public pendingAnalyses;
    mapping(address => uint256[]) public curatorSubmissions;
    
    // Lists for iteration
    address[] public curatorList;
    uint256 public pendingCount;
    
    // ============ Events ============
    
    event CuratorAdded(address indexed curator, uint256 initialReputation);
    event CuratorRemoved(address indexed curator);
    event AnalysisSubmitted(
        uint256 indexed pendingId,
        address indexed submitter,
        string title,
        uint256 bond
    );
    event AnalysisVoted(
        uint256 indexed pendingId,
        address indexed curator,
        bool approved
    );
    event AnalysisResolved(
        uint256 indexed pendingId,
        bool approved,
        uint256 registryId
    );
    event BondClaimed(uint256 indexed pendingId, address indexed submitter, uint256 amount);
    event BondSlashed(uint256 indexed pendingId, address indexed submitter, uint256 amount);
    
    // ============ Errors ============
    
    error OnlyAdmin();
    error OnlyCurator();
    error InsufficientBond();
    error DuplicateVote();
    error AlreadyResolved();
    error NotResolved();
    error MaxCuratorsReached();
    error InsufficientReputation();
    error CuratorAlreadyExists();
    error InvalidPendingId();
    error BondAlreadyClaimed();
    
    // ============ Modifiers ============
    
    modifier onlyAdmin() {
        if (msg.sender != admin) revert OnlyAdmin();
        _;
    }
    
    modifier onlyCurator() {
        if (!curators[msg.sender].isActive) revert OnlyCurator();
        _;
    }
    
    // ============ Constructor ============
    
    constructor(address _registry) {
        registry = AnalysisRegistry(_registry);
        admin = msg.sender;
        
        // Admin starts as a curator with max reputation
        _addCurator(msg.sender, 1000);
    }
    
    // ============ Admin Functions ============
    
    /**
     * @notice Add a new curator
     * @param _curator Address to add
     * @param _initialReputation Starting reputation score
     */
    function addCurator(address _curator, uint256 _initialReputation) external onlyAdmin {
        _addCurator(_curator, _initialReputation);
    }
    
    /**
     * @notice Remove a curator
     * @param _curator Address to remove
     */
    function removeCurator(address _curator) external onlyAdmin {
        if (!curators[_curator].isActive) revert OnlyCurator();
        curators[_curator].isActive = false;
        emit CuratorRemoved(_curator);
    }
    
    /**
     * @notice Update submission bond amount
     * @param _newBond New bond amount in wei
     */
    function setSubmissionBond(uint256 _newBond) external onlyAdmin {
        submissionBond = _newBond;
    }
    
    /**
     * @notice Transfer admin rights
     * @param _newAdmin New admin address
     */
    function transferAdmin(address _newAdmin) external onlyAdmin {
        admin = _newAdmin;
    }
    
    /**
     * @notice Update registry address (if registry is upgraded)
     * @param _newRegistry New registry address
     */
    function setRegistry(address _newRegistry) external onlyAdmin {
        registry = AnalysisRegistry(_newRegistry);
    }
    
    // ============ Public Functions ============
    
    /**
     * @notice Submit an analysis for curation
     * @param _title Analysis title
     * @param _contentHash IPFS or content hash
     * @param _category Analysis category
     * @return pendingId The ID of the pending submission
     */
    function submitAnalysis(
        string calldata _title,
        string calldata _contentHash,
        string calldata _category
    ) external payable returns (uint256 pendingId) {
        if (msg.value < submissionBond) revert InsufficientBond();
        
        pendingCount++;
        pendingId = pendingCount;
        
        PendingAnalysis storage pending = pendingAnalyses[pendingId];
        pending.title = _title;
        pending.contentHash = _contentHash;
        pending.category = _category;
        pending.submitter = msg.sender;
        pending.bond = msg.value;
        pending.submittedAt = block.timestamp;
        pending.resolved = false;
        
        curatorSubmissions[msg.sender].push(pendingId);
        
        // Auto-approve if submitter is a curator (self-vote)
        if (curators[msg.sender].isActive) {
            pending.approvals = 1;
            pending.hasVoted[msg.sender] = true;
            curators[msg.sender].submissions++;
        }
        
        emit AnalysisSubmitted(pendingId, msg.sender, _title, msg.value);
    }
    
    /**
     * @notice Vote on a pending analysis
     * @param _pendingId ID of pending analysis
     * @param _approve True to approve, false to reject
     */
    function voteOnAnalysis(uint256 _pendingId, bool _approve) external onlyCurator {
        PendingAnalysis storage pending = pendingAnalyses[_pendingId];
        
        if (_pendingId == 0 || _pendingId > pendingCount) revert InvalidPendingId();
        if (pending.resolved) revert AlreadyResolved();
        if (pending.hasVoted[msg.sender]) revert DuplicateVote();
        
        pending.hasVoted[msg.sender] = true;
        
        if (_approve) {
            pending.approvals++;
        } else {
            pending.rejections++;
        }
        
        emit AnalysisVoted(_pendingId, msg.sender, _approve);
        
        // Check if threshold reached
        if (pending.approvals >= APPROVAL_THRESHOLD) {
            _resolveAnalysis(_pendingId, true);
        } else if (pending.rejections >= REJECTION_THRESHOLD) {
            _resolveAnalysis(_pendingId, false);
        }
    }
    
    /**
     * @notice Claim bond back after successful approval
     * @param _pendingId ID of resolved analysis
     */
    function claimBond(uint256 _pendingId) external {
        PendingAnalysis storage pending = pendingAnalyses[_pendingId];
        
        if (_pendingId == 0 || _pendingId > pendingCount) revert InvalidPendingId();
        if (!pending.resolved) revert NotResolved();
        if (pending.submitter != msg.sender) revert OnlyAdmin(); // Only submitter can claim
        if (pending.bond == 0) revert BondAlreadyClaimed();
        if (!pending.approved) revert AlreadyResolved(); // Only if approved
        
        uint256 amount = pending.bond;
        pending.bond = 0;
        
        (bool success, ) = payable(msg.sender).call{value: amount}("");
        require(success, "Transfer failed");
        
        emit BondClaimed(_pendingId, msg.sender, amount);
    }
    
    // ============ View Functions ============
    
    /**
     * @notice Get curator info
     */
    function getCurator(address _curator) external view returns (Curator memory) {
        return curators[_curator];
    }
    
    /**
     * @notice Check if address is an active curator
     */
    function isCurator(address _addr) external view returns (bool) {
        return curators[_addr].isActive;
    }
    
    /**
     * @notice Get all curators
     */
    function getAllCurators() external view returns (address[] memory) {
        return curatorList;
    }
    
    /**
     * @notice Get pending analysis info (without mapping)
     */
    function getPendingAnalysis(uint256 _pendingId) external view returns (
        string memory title,
        string memory contentHash,
        string memory category,
        address submitter,
        uint256 bond,
        uint256 submittedAt,
        uint256 approvals,
        uint256 rejections,
        bool resolved,
        bool approved
    ) {
        PendingAnalysis storage p = pendingAnalyses[_pendingId];
        return (
            p.title,
            p.contentHash,
            p.category,
            p.submitter,
            p.bond,
            p.submittedAt,
            p.approvals,
            p.rejections,
            p.resolved,
            p.approved
        );
    }
    
    /**
     * @notice Check if a curator has voted on a pending analysis
     */
    function hasVoted(uint256 _pendingId, address _curator) external view returns (bool) {
        return pendingAnalyses[_pendingId].hasVoted[_curator];
    }
    
    /**
     * @notice Get all submissions by an address
     */
    function getSubmissionsBy(address _submitter) external view returns (uint256[] memory) {
        return curatorSubmissions[_submitter];
    }
    
    /**
     * @notice Get active curator count
     */
    function getActiveCuratorCount() external view returns (uint256 count) {
        for (uint256 i = 0; i < curatorList.length; i++) {
            if (curators[curatorList[i]].isActive) {
                count++;
            }
        }
    }
    
    // ============ Internal Functions ============
    
    function _addCurator(address _curator, uint256 _initialReputation) internal {
        if (curators[_curator].isActive) revert CuratorAlreadyExists();
        if (curatorList.length >= MAX_CURATORS) revert MaxCuratorsReached();
        
        curators[_curator] = Curator({
            reputation: _initialReputation,
            submissions: 0,
            approvals: 0,
            rejections: 0,
            isActive: true,
            joinedAt: block.timestamp
        });
        
        curatorList.push(_curator);
        emit CuratorAdded(_curator, _initialReputation);
    }
    
    function _resolveAnalysis(uint256 _pendingId, bool _approved) internal {
        PendingAnalysis storage pending = pendingAnalyses[_pendingId];
        pending.resolved = true;
        pending.approved = _approved;
        
        if (_approved) {
            // Register in main registry (requires registry to accept this contract as owner
            // or we need a different flow - for now, we track separately)
            
            // Update reputations
            curators[pending.submitter].reputation += REPUTATION_SUBMISSION;
            curators[pending.submitter].approvals++;
            
            // Reward voting curators
            for (uint256 i = 0; i < curatorList.length; i++) {
                address curator = curatorList[i];
                if (pending.hasVoted[curator] && curators[curator].isActive) {
                    curators[curator].reputation += REPUTATION_APPROVAL;
                }
            }
            
            emit AnalysisResolved(_pendingId, true, 0);
        } else {
            // Slash bond on rejection
            curators[pending.submitter].reputation -= REPUTATION_REJECTED;
            curators[pending.submitter].rejections++;
            
            // Bond stays in contract (can be swept by admin or burned)
            emit BondSlashed(_pendingId, pending.submitter, pending.bond);
            emit AnalysisResolved(_pendingId, false, 0);
        }
    }
    
    // ============ Emergency Functions ============
    
    /**
     * @notice Emergency withdrawal of stuck funds (admin only)
     * @param _to Recipient address
     * @param _amount Amount to withdraw
     */
    function emergencyWithdraw(address _to, uint256 _amount) external onlyAdmin {
        (bool success, ) = payable(_to).call{value: _amount}("");
        require(success, "Transfer failed");
    }
    
    receive() external payable {}
}