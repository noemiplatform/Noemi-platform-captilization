// SPDX-License-Identifier: MIT
// Compatible with OpenZeppelin Confidential Contracts ^0.3.2
pragma solidity ^0.8.27;

import {ZamaEthereumConfig} from "@fhevm/solidity/config/ZamaConfig.sol";
import {ERC7984} from "@openzeppelin/confidential-contracts/token/ERC7984/ERC7984.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract MyToken is ERC7984, ZamaEthereumConfig, Ownable, ReentrancyGuard {
    error BankNotSet();
    error UnauthorizedBank();
    error InvalidAmount();
    error InsufficientRewards();
    error RewardTransferFailed();

    address public bank;

    event BankUpdated(address indexed previousBank, address indexed newBank);
    event RewardsWithdrawn(address indexed bank, uint256 amount);

    constructor(address initialOwner)
        ERC7984("MyToken", "MTK", "")
        Ownable(initialOwner)
    {}

    receive() external payable {}

    function setBank(address newBank) external onlyOwner {
        address previousBank = bank;
        bank = newBank;
        emit BankUpdated(previousBank, newBank);
    }

    function withdrawRewards(uint256 amount)
        external
        nonReentrant
    {
        if (bank == address(0)) revert BankNotSet();
        if (msg.sender != bank) revert UnauthorizedBank();
        if (amount == 0) revert InvalidAmount();
        if (amount > address(this).balance) revert InsufficientRewards();

        (bool success,) = payable(bank).call{value: amount}("");
        if (!success) revert RewardTransferFailed();

        emit RewardsWithdrawn(bank, amount);
    }
}
