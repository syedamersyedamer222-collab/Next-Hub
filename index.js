const http = require("http");
const { Client, GatewayIntentBits, ActivityType } = require("discord.js");

// Lightweight HTTP server so Render & UptimeRobot keep the bot alive 24/7
const PORT = process.env.PORT || 3000;
http
  .createServer((req, res) => {
    res.writeHead(200, { "Content-Type": "text/plain" });
    res.end("Next Hub Bot is Online!");
  })
  .listen(PORT, () => console.log(`Keep-alive server listening on port ${PORT}`));

const client = new Client({
  intents: [GatewayIntentBits.Guilds],
});

client.once("ready", () => {
  console.log(`Logged in as ${client.user.tag}`);

  client.user.setPresence({
    status: "dnd", // Red Do Not Disturb dot
    activities: [
      {
        name: "dsc.gg/nexthub", // Shows as: Playing dsc.gg/nexthub
        type: ActivityType.Playing,
      },
    ],
  });
});

client.login(process.env.BOT_TOKEN);
