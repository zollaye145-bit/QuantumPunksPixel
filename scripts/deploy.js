const { ethers } = require("hardhat");
async function main() {
  const [d] = await ethers.getSigners();
  const treasury = process.env.TREASURY || d.address;
  const fee = process.env.FEE_RECIPIENT || d.address;
  const start = Math.floor(Date.now() / 1000) + Number(process.env.START_DELAY || 600);
  const F = await ethers.getContractFactory("Punks");
  const c = await F.deploy(
    process.env.NAME || "Punks", process.env.SYMBOL || "PUNK", process.env.BASE_URI,
    ethers.parseEther(process.env.BASE_PRICE || "0.0005"), start, 172800, treasury, fee
  );
  await c.waitForDeployment();
  console.log("Contract address:", await c.getAddress());
}
main().catch(e => { console.error(e); process.exit(1); });
