// SPDX-License-Identifier: MIT
// Compatible with OpenZeppelin Confidential Contracts ^0.3.2
pragma solidity ^0.8.27;

import {ZamaEthereumConfig} from "@fhevm/solidity/config/ZamaConfig.sol";
import {ERC7984} from "@openzeppelin/confidential-contracts/token/ERC7984/ERC7984.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract MyToken is ERC7984, ZamaEthereumConfig, Ownable {
    error InvalidRecipient();
    error InsufficientRewards();
    error RewardTransferFailed();

    event RewardsWithdrawn(address indexed recipient, uint256 amount);

    constructor(address initialOwner)
        ERC7984("MyToken", "MTK", "")
        Ownable(initialOwner)
    {}

    receive() external payable {}

    function withdrawRewards(address payable recipient, uint256 amount)
        external
        onlyOwner
    {
        if (recipient == address(0)) revert InvalidRecipient();
        if (amount > address(this).balance) revert InsufficientRewards();

        (bool success,) = recipient.call{value: amount}("");
        if (!success) revert RewardTransferFailed();

        emit RewardsWithdrawn(recipient, amount);
    }
}
