// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./AnalysisToken.sol";

/**
 * @title AnalysisRegistryV2
 * @notice Enhanced registry with NFT integration and curation support
 * @author ReldoTheScribe (@ReldoTheScribe)
 * 
 * This is an upgrade to AnalysisRegistry that:
 * - Mints soulbound NFTs for each registered analysis
 * - Supports delegated curation via AnalysisCurator
 * - Adds tagging system
 */
contract AnalysisRegistryV2 {
    
    struct Analysis {
        string title;
        string contentHash;
        string category;
        string[] tags;
        uint256 timestamp;
        address author;
        bool verified;
        uint256 tokenId;
        uint256 curatorScore;
    }
    
    uint256 public analysisCount;
    
    mapping(uint256 => Analysis) public analyses;
    mapping(string => uint256) public contentHashToId;
    mapping(address => uint256[]) public authorAnalyses;
    mapping(string => uint256[]) public categoryAnalyses;
    mapping(string => uint256[]) public tagAnalyses;
    
    address public owner;
    mapping(address => bool) public curators;
    
    AnalysisToken public tokenContract;
    
    event AnalysisRegistered(
        uint256 indexed id,
        string title,
        string contentHash,
        string category,
        address indexed author,
        uint256 tokenId
    );
    event AnalysisVerified(uint256 indexed id);
    event TagAdded(uint256 indexed id, string tag);
    event CuratorAdded(address indexed curator);
    event CuratorRemoved(address indexed curator);
    event TokenContractUpdated(address indexed newContract);
    
    error OnlyOwner();
    error OnlyCurator();
    error DuplicateContent();
    error AnalysisNotFound();
    error EmptyTitle();
    error EmptyContentHash();
    error InvalidTokenContract();
    error TagLimitReached();
    
    modifier onlyOwner() {
        if (msg.sender != owner) revert OnlyOwner();
        _;
    }
    
    modifier onlyCurator() {
        if (!curators[msg.sender] && msg.sender != owner) revert OnlyCurator();
        _;
    }
    
    constructor(address _tokenContract) {
        owner = msg.sender;
        curators[msg.sender] = true;
        
        if (_tokenContract == address(0)) revert InvalidTokenContract();
        tokenContract = AnalysisToken(_tokenContract);
        
        analysisCount = 0;
    }
    
    /**
     * @notice Register a new analysis with tags
     */
    function registerAnalysis(
        string calldata _title,
        string calldata _contentHash,
        string calldata _category,
        string[] calldata _tags
    ) external onlyCurator returns (uint256 id) {
        return _registerAnalysis(_title, _contentHash, _category, _tags);
    }
    
    /**
     * @notice Register a new analysis without tags (backward compatible)
     */
    function registerAnalysis(
        string calldata _title,
        string calldata _contentHash,
        string calldata _category
    ) external onlyCurator returns (uint256 id) {
        string[] memory emptyTags = new string[](0);
        return _registerAnalysis(_title, _contentHash, _category, emptyTags);
    }
    
    /**
     * @notice Internal registration logic
     */
    function _registerAnalysis(
        string calldata _title,
        string calldata _contentHash,
        string calldata _category,
        string[] memory _tags
    ) internal returns (uint256 id) {
        if (bytes(_title).length == 0) revert EmptyTitle();
        if (bytes(_contentHash).length == 0) revert EmptyContentHash();
        if (contentHashToId[_contentHash] != 0) revert DuplicateContent();
        if (_tags.length > 10) revert TagLimitReached();
        
        analysisCount++;
        id = analysisCount;
        
        analyses[id] = Analysis({
            title: _title,
            contentHash: _contentHash,
            category: _category,
            tags: _tags,
            timestamp: block.timestamp,
            author: msg.sender,
            verified: true,
            tokenId: 0,
            curatorScore: 100
        });
        
        contentHashToId[_contentHash] = id;
        authorAnalyses[msg.sender].push(id);
        categoryAnalyses[_category].push(id);
        
        for (uint256 i = 0; i < _tags.length; i++) {
            tagAnalyses[_tags[i]].push(id);
        }
        
        uint256 tokenId = tokenContract.mintAnalysis(
            msg.sender,
            id,
            _title,
            _contentHash,
            _category,
            100
        );
        
        analyses[id].tokenId = tokenId;
        
        emit AnalysisRegistered(id, _title, _contentHash, _category, msg.sender, tokenId);
    }
    
    function addTags(uint256 _id, string[] calldata _tags) external onlyCurator {
        if (_id == 0 || _id > analysisCount) revert AnalysisNotFound();
        if (analyses[_id].tags.length + _tags.length > 10) revert TagLimitReached();
        
        for (uint256 i = 0; i < _tags.length; i++) {
            analyses[_id].tags.push(_tags[i]);
            tagAnalyses[_tags[i]].push(_id);
            emit TagAdded(_id, _tags[i]);
        }
    }
    
    function verifyAnalysis(uint256 _id) external onlyOwner {
        if (_id == 0 || _id > analysisCount) revert AnalysisNotFound();
        analyses[_id].verified = true;
        emit AnalysisVerified(_id);
    }
    
    function addCurator(address _curator) external onlyOwner {
        curators[_curator] = true;
        emit CuratorAdded(_curator);
    }
    
    function removeCurator(address _curator) external onlyOwner {
        curators[_curator] = false;
        emit CuratorRemoved(_curator);
    }
    
    function setTokenContract(address _newContract) external onlyOwner {
        if (_newContract == address(0)) revert InvalidTokenContract();
        tokenContract = AnalysisToken(_newContract);
        emit TokenContractUpdated(_newContract);
    }
    
    function transferOwnership(address _newOwner) external onlyOwner {
        owner = _newOwner;
    }
    
    function getAnalysis(uint256 _id) external view returns (Analysis memory) {
        if (_id == 0 || _id > analysisCount) revert AnalysisNotFound();
        return analyses[_id];
    }
    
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
    
    function getAnalysesByAuthor(address _author) external view returns (uint256[] memory) {
        return authorAnalyses[_author];
    }
    
    function getAnalysesByCategory(string calldata _category) external view returns (uint256[] memory) {
        return categoryAnalyses[_category];
    }
    
    function getAnalysesByTag(string calldata _tag) external view returns (uint256[] memory) {
        return tagAnalyses[_tag];
    }
    
    function getAnalysisCount() external view returns (uint256) {
        return analysisCount;
    }
    
    function isContentHashRegistered(string calldata _contentHash) external view returns (bool) {
        return contentHashToId[_contentHash] != 0;
    }
    
    function isCurator(address _addr) external view returns (bool) {
        return curators[_addr];
    }
}