const { ethers } = require("hardhat");

async function main() {
  const txHash = "0x2a0e542c1a527c47e91c47383d4f88baf3ce6cf8781fde828abcc33196c4e461";

  // Get transaction
  const tx = await ethers.provider.getTransaction(txHash);
  console.log("Full Transaction Object:\n", tx);

  // Get transaction receipt
  const receipt = await ethers.provider.getTransactionReceipt(txHash);
  console.log("Transaction Receipt:\n", receipt);
}

main().catch(console.error);
