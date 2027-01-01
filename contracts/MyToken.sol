// SPDX-License-Identifier: UNLICENSED
// Copyright (c) 2027 Lashawn Spencer and Justine Spencer.
// All rights reserved. Owners: Noemi Platform Capitalization.
// Compatible with OpenZeppelin Confidential Contracts ^0.3.2
pragma solidity ^0.8.27;

import {ZamaEthereumConfig} from "@fhevm/solidity/config/ZamaConfig.sol";
import {ERC7984} from "@openzeppelin/confidential-contracts/token/ERC7984/ERC7984.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

interface IRewardReceiver {
    function receiveRewards() external payable;
}

interface IERC165 {
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}

contract MyToken is ERC7984, ZamaEthereumConfig, Ownable, ReentrancyGuard {
    bytes4 private constant REWARD_RECEIVER_INTERFACE_ID =
        bytes4(keccak256("receiveRewards()"));

    error BankNotSet();
    error UnauthorizedManager();
    error InvalidAddress();
    error InvalidAmount();
    error InsufficientRewards();
    error InvalidBankContract();

    address public bank;
    address public coOwner;

    event BankUpdated(address indexed previousBank, address indexed newBank);
    event CoOwnerUpdated(address indexed previousCoOwner, address indexed newCoOwner);
    event RewardsWithdrawn(address indexed bank, uint256 amount);

    constructor(address initialOwner, address initialCoOwner)
        ERC7984("MyToken", "MTK", "")
        Ownable(initialOwner)
    {
        if (initialOwner == address(0) || initialCoOwner == address(0)) {
            revert InvalidAddress();
        }
        coOwner = initialCoOwner;
    }

    modifier onlyOwnerOrCoOwner() {
        if (msg.sender != owner() && msg.sender != coOwner) {
            revert UnauthorizedManager();
        }
        _;
    }

    receive() external payable {}

    function setCoOwner(address newCoOwner) external onlyOwner {
        if (newCoOwner == address(0)) revert InvalidAddress();

        address previousCoOwner = coOwner;
        coOwner = newCoOwner;
        emit CoOwnerUpdated(previousCoOwner, newCoOwner);
    }

    function setBank(address newBank) external onlyOwnerOrCoOwner {
        if (newBank == address(0)) revert InvalidAddress();
        if (newBank.code.length == 0) revert InvalidBankContract();

        try IERC165(newBank).supportsInterface(REWARD_RECEIVER_INTERFACE_ID)
            returns (bool supported)
        {
            if (!supported) revert InvalidBankContract();
        } catch {
            revert InvalidBankContract();
        }

        address previousBank = bank;
        bank = newBank;
        emit BankUpdated(previousBank, newBank);
    }

    function withdrawRewards(uint256 amount)
        external
        onlyOwnerOrCoOwner
        nonReentrant
    {
        if (bank == address(0)) revert BankNotSet();
        if (amount == 0) revert InvalidAmount();
        if (amount > address(this).balance) revert InsufficientRewards();

        IRewardReceiver(bank).receiveRewards{value: amount}();

        emit RewardsWithdrawn(bank, amount);
    }
}
