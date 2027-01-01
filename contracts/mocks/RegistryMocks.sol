// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.27;

contract RegistryBankMock {
    bytes4 private constant REWARD_RECEIVER_INTERFACE_ID = bytes4(keccak256("receiveRewards()"));

    function supportsInterface(bytes4 interfaceId) external pure returns (bool) {
        return interfaceId == 0x01ffc9a7 || interfaceId == REWARD_RECEIVER_INTERFACE_ID;
    }

    function receiveRewards() external payable {}
}

contract RegistryNonReceiverMock {
    function supportsInterface(bytes4 interfaceId) external pure returns (bool) {
        return interfaceId == 0x01ffc9a7;
    }
}

contract RegistryTokenMock {
    address public bank;

    constructor(address bank_) {
        bank = bank_;
    }
}
