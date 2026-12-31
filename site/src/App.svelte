<script>
  const base = import.meta.env.BASE_URL;

  const constellations = [
    { name: 'Ursa Major', nickname: 'the Great Bear' },
    { name: 'Ursa Minor', nickname: 'the Little Bear' },
    { name: 'Cassiopeia', nickname: 'the Queen' },
    { name: 'Orion', nickname: 'the Hunter' },
    { name: 'Cygnus', nickname: 'the Swan' },
    { name: 'Lyra', nickname: 'the Lyre' },
    { name: 'Aquila', nickname: 'the Eagle' },
    { name: 'Pegasus', nickname: 'the Winged Horse' },
    { name: 'Andromeda', nickname: 'the Princess' },
    { name: 'Perseus', nickname: 'the Hero' },
    { name: 'Taurus', nickname: 'the Bull' },
    { name: 'Leo', nickname: 'the Lion' },
  ];

  const screens = [
    { image: `${base}screens/home.jpg`, text: 'Pick a photo of the night sky' },
    { image: `${base}screens/result.jpg`, text: 'The constellation is drawn and every star gets its name' },
    { image: `${base}screens/star.jpg`, text: 'Tap a star to open its card' },
  ];

  const tips = [
    { title: 'The whole constellation', text: 'Frame one of the 12 constellations in full. Half a constellation is not enough.' },
    { title: 'The main lens', text: 'Use the ×1 lens of the phone. With the zoom or the ultra wide lens, the constellations are too big or too small.' },
    { title: 'A still phone', text: 'Put the phone on a tripod or lean it on something, so that the stars stay sharp points.' },
    { title: 'No lights in the frame', text: 'Street lights and lit windows can be taken for stars. A clear sky works best, a cloud is enough to hide a constellation.' },
    { title: 'The original photo', text: 'Pick the photo itself, not a copy sent through a messaging app, which compresses it.' },
  ];

  let split = $state(50);
</script>

<header>
  <img class="logo" src="{base}logo.png" alt="Constellia" />
</header>

<main>
  <img class="banner" src="{base}banniere.jpg" alt="The Big Dipper in the night sky, with its lines" />

  <h1>Recognize the stars in a photo of the sky</h1>
  <p class="soft">
    Constellia is a phone app. It recognizes the constellations in a photo of the night sky,
    then gives the name of every star.
  </p>

  <h2>How it works</h2>
  <ol class="steps">
    <li>
      <strong>You take a photo</strong>
      <p class="soft">Or pick one from your gallery. No network needed.</p>
    </li>
    <li>
      <strong>The AI finds the constellations</strong>
      <p class="soft">A YOLO model, trained on sky maps, draws a box around each constellation it recognizes.</p>
    </li>
    <li>
      <strong>Geometry names the stars</strong>
      <p class="soft">
        The constellation's drawing is fitted onto the stars of the photo. From it we work out where
        the phone was pointing, then name every star in the Hipparcos catalogue.
      </p>
    </li>
  </ol>

  <h2>The app</h2>
  <ul class="screens">
    {#each screens as screen}
      <li>
        <img src={screen.image} alt={screen.text} />
        <p class="soft">{screen.text}</p>
      </li>
    {/each}
  </ul>

  <h2>Before and after</h2>
  <p class="soft">Slide over the photo to see what the app adds to it.</p>
  <div class="compare">
    <img src="{base}compare/after.jpg" alt="The photo with the Big Dipper drawn and its stars named" />
    <img class="before" src="{base}compare/before.jpg" alt="The photo as it was taken" style:clip-path="inset(0 {100 - split}% 0 0)" />
    <div class="split" style:left="{split}%"></div>
    <input type="range" min="0" max="100" bind:value={split} aria-label="Before and after" />
  </div>

  <h2>The 12 constellations it knows</h2>
  <p class="soft">
    The AI was trained to find these constellations, all visible from France. As soon as it finds
    one, the other stars of the photo get their names too.
  </p>
  <ul class="constellations">
    {#each constellations as constellation}
      <li>
        <strong>{constellation.name}</strong>
        <span class="soft">{constellation.nickname}</span>
      </li>
    {/each}
  </ul>

  <h2>Tips for a good photo</h2>
  <ul class="tips">
    {#each tips as tip}
      <li>
        <strong>{tip.title}</strong>
        <p class="soft">{tip.text}</p>
      </li>
    {/each}
  </ul>
</main>

<footer>
  <p class="soft">Made by Mikail, Hugo, Kylian and Gatien, for a student project (SAE 501).</p>
  <a href="https://github.com/constellia-app/constellia">The code on GitHub</a>
</footer>

<style>
  header {
    max-width: 900px;
    margin: 0 auto;
    padding: 16px;
  }

  .logo {
    display: block;
    height: 28px;
    filter: invert(1);
  }

  .banner {
    display: block;
    width: 100%;
    max-height: 360px;
    object-fit: cover;
    border-radius: 24px;
  }

  .steps,
  .tips {
    list-style: none;
    padding: 0;
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(240px, 1fr));
    gap: 12px;
  }

  .steps li,
  .tips li {
    background: var(--night-light);
    border-radius: 24px;
    padding: 20px;
  }

  .steps p,
  .tips p {
    margin: 6px 0 0;
  }

  .screens {
    list-style: none;
    padding: 0;
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(150px, 240px));
    justify-content: center;
    gap: 20px;
  }

  .screens img {
    display: block;
    box-sizing: border-box;
    width: 100%;
    border: 6px solid var(--night-light);
    border-radius: 28px;
  }

  .screens p {
    margin: 10px 4px 0;
    text-align: center;
  }

  footer {
    max-width: 900px;
    margin: 0 auto;
    padding: 24px 16px 40px;
    border-top: 1px solid var(--night-light);
  }

  footer p {
    margin: 0 0 6px;
  }

  footer a {
    color: white;
  }

  .compare {
    position: relative;
    max-width: 420px;
    margin: 0 auto;
    border-radius: 24px;
    overflow: hidden;
  }

  .compare img {
    display: block;
    width: 100%;
  }

  .compare .before {
    position: absolute;
    inset: 0;
  }

  .split {
    position: absolute;
    top: 0;
    bottom: 0;
    width: 2px;
    margin-left: -1px;
    background: white;
    pointer-events: none;
  }

  .compare input {
    position: absolute;
    inset: 0;
    width: 100%;
    height: 100%;
    margin: 0;
    opacity: 0;
    cursor: ew-resize;
  }

  .constellations {
    list-style: none;
    padding: 0;
    display: grid;
    grid-template-columns: repeat(4, 1fr);
    gap: 12px;
  }

  @media (max-width: 600px) {
    .constellations {
      grid-template-columns: repeat(2, 1fr);
    }
  }

  .constellations li {
    display: flex;
    flex-direction: column;
    background: var(--night-light);
    border-radius: 16px;
    padding: 14px 16px;
  }
</style>
