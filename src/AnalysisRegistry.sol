// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title AnalysisRegistry
 * @notice A permanent on-chain registry for Ethereum network analysis findings
 * @author ReldoTheScribe (@ReldoTheScribe)
 */
contract AnalysisRegistry {
    
    struct Analysis {
        string title;
        string contentHash;      // IPFS hash or similar
        string category;         // e.g., "consensus", "p2p", "mev"
        uint256 timestamp;
        address author;
        bool verified;
    }
    
    // Counter for analysis IDs
    uint256 public analysisCount;
    
    // Mapping from analysis ID to Analysis
    mapping(uint256 => Analysis) public analyses;
    
    // Mapping from content hash to analysis ID (prevents duplicates)
    mapping(string => uint256) public contentHashToId;
    
    // Author address (only this address can register analyses)
    address public owner;
    
    // Events
    event AnalysisRegistered(
        uint256 indexed id,
        string title,
        string contentHash,
        string category,
        uint256 timestamp
    );
    
    event AnalysisVerified(uint256 indexed id);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    
    // Errors
    error OnlyOwner();
    error DuplicateContent();
    error AnalysisNotFound();
    error EmptyTitle();
    error EmptyContentHash();
    
    modifier onlyOwner() {
        if (msg.sender != owner) revert OnlyOwner();
        _;
    }
    
    constructor() {
        owner = msg.sender;
        analysisCount = 0;
    }
    
    /**
     * @notice Register a new analysis
     * @param _title Analysis title
     * @param _contentHash IPFS or other content hash
     * @param _category Analysis category
     * @return id The assigned analysis ID
     */
    function registerAnalysis(
        string calldata _title,
        string calldata _contentHash,
        string calldata _category
    ) external onlyOwner returns (uint256 id) {
        if (bytes(_title).length == 0) revert EmptyTitle();
        if (bytes(_contentHash).length == 0) revert EmptyContentHash();
        if (contentHashToId[_contentHash] != 0) revert DuplicateContent();
        
        analysisCount++;
        id = analysisCount;
        
        analyses[id] = Analysis({
            title: _title,
            contentHash: _contentHash,
            category: _category,
            timestamp: block.timestamp,
            author: msg.sender,
            verified: false
        });
        
        contentHashToId[_contentHash] = id;
        
        emit AnalysisRegistered(id, _title, _contentHash, _category, block.timestamp);
    }
    
    /**
     * @notice Mark an analysis as verified (e.g., after peer review)
     * @param _id Analysis ID to verify
     */
    function verifyAnalysis(uint256 _id) external onlyOwner {
        if (_id == 0 || _id > analysisCount) revert AnalysisNotFound();
        analyses[_id].verified = true;
        emit AnalysisVerified(_id);
    }
    
    /**
     * @notice Transfer ownership to a new address
     * @param _newOwner New owner address
     */
    function transferOwnership(address _newOwner) external onlyOwner {
        address previousOwner = owner;
        owner = _newOwner;
        emit OwnershipTransferred(previousOwner, _newOwner);
    }
    
    /**
     * @notice Get analysis by ID
     * @param _id Analysis ID
     * @return Analysis struct
     */
    function getAnalysis(uint256 _id) external view returns (Analysis memory) {
        if (_id == 0 || _id > analysisCount) revert AnalysisNotFound();
        return analyses[_id];
    }
    
    /**
     * @notice Get multiple analyses at once (for pagination)
     * @param _start Start ID (inclusive)
     * @param _end End ID (inclusive)
     * @return Array of Analysis structs
     */
    function getAnalysesInRange(uint256 _start, uint256 _end) 
        external 
        view 
        returns (Analysis[] memory) 
    {
        if (_start == 0 || _end > analysisCount || _start > _end) {
            revert AnalysisNotFound();
        }
        
        uint256 length = _end - _start + 1;
        Analysis[] memory result = new Analysis[](length);
        
        for (uint256 i = 0; i < length; i++) {
            result[i] = analyses[_start + i];
        }
        
        return result;
    }
    
    /**
     * @notice Get total count of registered analyses
     */
    function getAnalysisCount() external view returns (uint256) {
        return analysisCount;
    }
    
    /**
     * @notice Check if content hash is already registered
     * @param _contentHash Content hash to check
     * @return True if registered, false otherwise
     */
    function isContentHashRegistered(string calldata _contentHash) 
        external 
        view 
        returns (bool) 
    {
        return contentHashToId[_contentHash] != 0;
    }
}