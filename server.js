import express from "express";
import { v4 as uuid } from "uuid";
import path from "path";
import { fileURLToPath } from "url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const app = express();
app.use(express.json());

const jobs = new Map();

app.post("/generate", (req, res) => {
  const { prompt } = req.body || {};
  const jobId = uuid();
  jobs.set(jobId, { status: "queued", prompt });

  setTimeout(() => {
    jobs.set(jobId, {
      status: "succeeded",
      videoUrl:
        "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4"
    });
  }, 10000);

  res.json({ jobId });
});

app.get("/status/:id", (req, res) => {
  const job = jobs.get(req.params.id);
  if (!job) return res.status(404).json({ status: "not_found" });
  res.json(job);
});

// Flutter web build'i servis et
const webDir = path.resolve(__dirname, "../build/web");
app.use(express.static(webDir));
app.get("*", (req, res) => res.sendFile(path.join(webDir, "index.html")));

const port = process.env.PORT || 8787;
app.listen(port, () => console.log(`Server http://localhost:${port}`));
