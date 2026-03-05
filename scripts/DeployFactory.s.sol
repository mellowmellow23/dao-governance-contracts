// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../contracts/VotingFactory.sol";

contract DeployFactory is Script {
    function run() external returns (VotingFactory factory) {
        uint256 pk = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(pk);
        factory = new VotingFactory();
        vm.stopBroadcast();
    }
}