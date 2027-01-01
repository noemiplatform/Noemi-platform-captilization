// SPDX-License-Identifier: UNLICENSED
// Copyright (c) 2027 Lashawn Spencer and Justine Spencer.
// All rights reserved. Owners: Noemi Platform Capitalization.
pragma solidity ^0.8.27;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

interface IRegistryRewardReceiver {
    function receiveRewards() external payable;
}

interface IRegistryERC165 {
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}

interface ITokenBankView {
    function bank() external view returns (address);
}

contract DeploymentRegistry is Ownable {
    enum Status {
        Active,
        Superseded
    }

    struct DeploymentRecord {
        address token;
        address implementation;
        address bank;
        bytes32 codeHash;
        string version;
        uint256 chainId;
        uint256 recordedAt;
        uint256 predecessorId;
        Status status;
    }

    bytes4 private constant REWARD_RECEIVER_INTERFACE_ID =
        bytes4(keccak256("receiveRewards()"));

    error UnauthorizedManager();
    error InvalidAddress();
    error InvalidBank();
    error InvalidToken();
    error BankMismatch();
    error InvalidVersion();
    error InvalidAssociate();
    error InvalidImplementation();
    error UnknownDeployment();
    error DeploymentNotActive();
    error ActiveRecordExists();

    address public coOwner;
    uint256 public nextRecordId = 1;

    mapping(uint256 recordId => DeploymentRecord) private _records;
    mapping(uint256 recordId => address[]) private _associates;
    mapping(address token => uint256 recordId) public activeRecordForToken;

    event CoOwnerUpdated(address indexed previousCoOwner, address indexed newCoOwner);
    event DeploymentRecorded(
        uint256 indexed recordId,
        address indexed token,
        address indexed bank,
        address implementation,
        bytes32 codeHash,
        string version,
        uint256 chainId,
        uint256 predecessorId,
        address[] associates
    );
    event DeploymentSuperseded(uint256 indexed previousRecordId, uint256 indexed successorRecordId);

    constructor(address initialOwner, address initialCoOwner) Ownable(initialOwner) {
        if (initialCoOwner == address(0)) revert InvalidAddress();
        coOwner = initialCoOwner;
    }

    modifier onlyOwnerOrCoOwner() {
        if (msg.sender != owner() && msg.sender != coOwner) {
            revert UnauthorizedManager();
        }
        _;
    }

    function setCoOwner(address newCoOwner) external onlyOwner {
        if (newCoOwner == address(0)) revert InvalidAddress();
        address previousCoOwner = coOwner;
        coOwner = newCoOwner;
        emit CoOwnerUpdated(previousCoOwner, newCoOwner);
    }

    function recordDeployment(
        address token,
        address implementation,
        address bank,
        string calldata version,
        address[] calldata associates
    ) external onlyOwnerOrCoOwner returns (uint256 recordId) {
        recordId = _record(token, implementation, bank, version, associates, 0, 0);
    }

    function recordUpgrade(
        uint256 previousRecordId,
        address newToken,
        address newImplementation,
        address newBank,
        string calldata newVersion,
        address[] calldata associates
    ) external onlyOwnerOrCoOwner returns (uint256 newRecordId) {
        DeploymentRecord storage previous = _records[previousRecordId];
        if (previous.token == address(0)) revert UnknownDeployment();
        if (previous.status != Status.Active) revert DeploymentNotActive();
        if (activeRecordForToken[previous.token] != previousRecordId) revert DeploymentNotActive();

        uint256 expectedActiveId = newToken == previous.token ? previousRecordId : 0;
        newRecordId = _record(
            newToken,
            newImplementation,
            newBank,
            newVersion,
            associates,
            previousRecordId,
            expectedActiveId
        );

        previous.status = Status.Superseded;
        if (newToken != previous.token) activeRecordForToken[previous.token] = 0;
        emit DeploymentSuperseded(previousRecordId, newRecordId);
    }

    function getDeployment(uint256 recordId)
        external
        view
        returns (DeploymentRecord memory record, address[] memory associates)
    {
        record = _records[recordId];
        if (record.token == address(0)) revert UnknownDeployment();
        associates = _associates[recordId];
    }

    function _record(
        address token,
        address implementation,
        address bank,
        string calldata version,
        address[] calldata associates,
        uint256 predecessorId,
        uint256 expectedActiveId
    ) private returns (uint256 recordId) {
        if (token == address(0) || bank == address(0)) revert InvalidAddress();
        if (token.code.length == 0) revert InvalidToken();
        if (bank.code.length == 0) revert InvalidBank();
        if (bytes(version).length == 0) revert InvalidVersion();
        if (activeRecordForToken[token] != expectedActiveId) revert ActiveRecordExists();
        if (implementation != address(0) && implementation.code.length == 0) {
            revert InvalidImplementation();
        }

        bool supported;
        try IRegistryERC165(bank).supportsInterface(REWARD_RECEIVER_INTERFACE_ID) returns (bool result) {
            supported = result;
        } catch {
            revert InvalidBank();
        }
        if (!supported) revert InvalidBank();

        address configuredBank;
        try ITokenBankView(token).bank() returns (address result) {
            configuredBank = result;
        } catch {
            revert InvalidToken();
        }
        if (configuredBank != bank) revert BankMismatch();

        for (uint256 i; i < associates.length; ++i) {
            if (associates[i] == address(0)) revert InvalidAssociate();
        }

        recordId = nextRecordId++;
        bytes32 codeHash = implementation == address(0) ? token.codehash : implementation.codehash;
        _records[recordId] = DeploymentRecord({
            token: token,
            implementation: implementation,
            bank: bank,
            codeHash: codeHash,
            version: version,
            chainId: block.chainid,
            recordedAt: block.timestamp,
            predecessorId: predecessorId,
            status: Status.Active
        });
        activeRecordForToken[token] = recordId;

        for (uint256 i; i < associates.length; ++i) {
            _associates[recordId].push(associates[i]);
        }

        emit DeploymentRecorded(
            recordId,
            token,
            bank,
            implementation,
            codeHash,
            version,
            block.chainid,
            predecessorId,
            associates
        );
    }
}
