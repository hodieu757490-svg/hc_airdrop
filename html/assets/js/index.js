var resourceName = 'hc_airdrop'
var timeset = {}
var fate = {}
var statust = {}
var eventid = {}
var airid = {}
var picid = {}
var selectbox = ''
var selectW = 0
var namebox = ''
var typetbox = ''
var boxSet = {}
let pathimg = ''
let sound = {}
let winnerDanceAudio = null
const container2 = document.querySelector('.rows');
let soundname, sounduse, soundvolume;
var timecount = []
const selected = document.querySelector('.dropdown-selected');
const options = document.querySelector('.dropdown-options');
let typeselect = ''
var statustxt = {}
let list = [];

selected.addEventListener('click', () => {
    options.classList.toggle('show');
});

function playSound(fileName, vol) {
    if (!fileName) return;
    var soundend = new Audio('nui://' + resourceName + '/html/assets/audio/' + fileName);
    soundend.volume = vol !== undefined ? vol : 0.5;
    soundend.play().catch(() => {});
}

$(document).ready(function() {
    $(document).keydown(e => {
        if (e.keyCode === 27) {
            Close();
        }
    });
});

let teamMetaCache = {};
let teamMaxCache = {};
let myTeamCache = null;
let matchLive = false;
let joinedWaiting = false;
let matchTimerInterval = null;
let matchSecondsLeft = 0;

function formatMMSS(totalSec) {
    totalSec = Math.max(0, Math.floor(Number(totalSec) || 0));
    const mins = String(Math.floor(totalSec / 60)).padStart(2, '0');
    const secs = String(totalSec % 60).padStart(2, '0');
    return mins + ':' + secs;
}

function stopMatchCountdown() {
    if (matchTimerInterval) {
        clearInterval(matchTimerInterval);
        matchTimerInterval = null;
    }
}

function startMatchCountdown(durationSec) {
    stopMatchCountdown();
    matchSecondsLeft = Math.max(0, Math.floor(Number(durationSec) || 900));
    $('#hud-center-timer').text(formatMMSS(matchSecondsLeft));

    matchTimerInterval = setInterval(function() {
        if (matchSecondsLeft > 0) {
            matchSecondsLeft--;
            $('#hud-center-timer').text(formatMMSS(matchSecondsLeft));
        } else {
            stopMatchCountdown();
            $('#hud-center-timer').text('00:00');
        }
    }, 1000);
}

function renderWaitingHintBar() {
    if (matchLive) return;
    if (joinedWaiting) {
        $('.detail-btn').html('<span class="hint-group is-joined"><span class="hud-joined-check">✓</span> ĐÃ THAM GIA</span>').show();
    } else {
        $('.detail-btn').html('<span class="hint-group"><kbd class="hud-key">O</kbd> THAM GIA</span>').show();
    }
}

function resetTeamBarWaiting() {
    stopMatchCountdown();
    matchLive = false;
    joinedWaiting = false;
    myTeamCache = null;
    teamMetaCache = {};
    teamMaxCache = {};
    $('.con.airdrop-hud-wrap').removeClass('is-live');
    $('#hud-center-shield').removeClass('can-open');
    $('#hud-center-sub').html('<span class="sub-accent">CÒN 4 ĐỘI</span> &bull; ĐANG TRANH ĐẤU');
    $('#hud-center-timer').text('15:00');
    for (let t = 1; t <= 4; t++) {
        const card = $('#team-card-' + t);
        card.removeClass('is-dead is-mine');
        card.find('.team-mine-badge').hide();
        $('#team-count-' + t).text('0/0');
    }
}

function updateTeamBarCounts(countsObj, myTeamId, aliveTeams, maxCountsObj) {
    matchLive = true;
    const isArr = Array.isArray(countsObj);
    const isMaxArr = Array.isArray(maxCountsObj);

    for (let t = 1; t <= 4; t++) {
        const card = $('#team-card-' + t);
        let count = 0;
        if (countsObj) {
            const raw = isArr ? countsObj[t - 1] : (countsObj[t] !== undefined ? countsObj[t] : countsObj[String(t)]);
            count = Number(raw || 0);
        }

        if (maxCountsObj) {
            const rawMax = isMaxArr ? maxCountsObj[t - 1] : (maxCountsObj[t] !== undefined ? maxCountsObj[t] : maxCountsObj[String(t)]);
            if (rawMax !== undefined && rawMax !== null) {
                teamMaxCache[t] = Number(rawMax || 0);
            }
        }
        if (teamMaxCache[t] === undefined) {
            teamMaxCache[t] = count;
        } else if (count > teamMaxCache[t]) {
            teamMaxCache[t] = count;
        }

        $('#team-count-' + t).text(count + '/' + teamMaxCache[t]);

        if (count <= 0) {
            card.addClass('is-dead');
        } else {
            card.removeClass('is-dead');
        }

        if (myTeamId && Number(myTeamId) === t) {
            card.addClass('is-mine');
            card.find('.team-mine-badge').show();
        } else if (myTeamId !== undefined) {
            card.removeClass('is-mine');
            card.find('.team-mine-badge').hide();
        }
    }

    const shield = $('#hud-center-shield');
    if (aliveTeams === 1) {
        shield.addClass('can-open');
        $('#hud-center-sub').html('<span class="sub-accent">CHỈ CÒN 1 ĐỘI</span> &bull; MỞ THÍNH NGAY!');
    } else {
        shield.removeClass('can-open');
        $('#hud-center-sub').html('<span class="sub-accent">CÒN ' + (aliveTeams || 0) + ' ĐỘI</span> &bull; WAVE ROLEPLAY');
    }
}

window.addEventListener('message', async function(e) {
    if (e.data.action == 'play_audio') {
        if (winnerDanceAudio) {
            winnerDanceAudio.pause();
            winnerDanceAudio.currentTime = 0;
        }
        winnerDanceAudio = new Audio('nui://' + resourceName + '/html/assets/audio/' + e.data.file);
        winnerDanceAudio.preload = 'auto';
        winnerDanceAudio.volume = e.data.volume !== undefined ? e.data.volume : 0.7;
        winnerDanceAudio.play().catch((error) => console.error('Failed to play winner dance audio:', error));
        return;
    } else if (e.data.action == 'stop_audio') {
        if (winnerDanceAudio) {
            winnerDanceAudio.pause();
            winnerDanceAudio.currentTime = 0;
            winnerDanceAudio = null;
        }
        return;
    } else if (e.data.action == 'joined_waiting') {
        joinedWaiting = true;
        renderWaitingHintBar();
        return;
    } else if (e.data.action == 'left_waiting') {
        joinedWaiting = false;
        renderWaitingHintBar();
        return;
    } else if (e.data.action == 'match_start') {
        myTeamCache = e.data.myTeam;
        const counts = {};
        const maxCounts = {};
        if (e.data.teams) {
            $.each(e.data.teams, function(idx, item) {
                if (item && item.id) {
                    teamMetaCache[item.id] = item;
                    counts[item.id] = item.count || 0;
                    maxCounts[item.id] = item.maxCount !== undefined ? item.maxCount : (item.count || 0);
                    if (item.name) {
                        $('#team-name-' + item.id).text(String(item.name).toUpperCase());
                    }
                }
            });
        }
        updateTeamBarCounts(counts, myTeamCache, e.data.aliveTeams, e.data.maxCounts || maxCounts);
        startMatchCountdown(e.data.matchDuration || 900);
        $('.con.airdrop-hud-wrap').addClass('is-live');
        $('.con').css('display', 'flex');
        return;
    } else if (e.data.action == 'update_teams') {
        if (myTeamCache) {
            updateTeamBarCounts(e.data.counts, myTeamCache, e.data.aliveTeams, e.data.maxCounts);
        }
        return;
    } else if (e.data.action == 'hide_teams') {
        resetTeamBarWaiting();
        $('.con').hide();
        return;
    }

    if (e.data.action == 'start') {
        sound = e.data.SoundList
        resetTeamBarWaiting();
        renderWaitingHintBar();
        $('.con').css('display', 'flex')
        soundname = sound.airdrop
        sounduse = e.data.Sound.enable
        soundvolume = e.data.Sound.volume

        airlist(e.data.data, e.data.Locale)
    } else if (e.data.action == 'airdrop_started') {
        if (!myTeamCache) {
            $('.con').hide();
        } else {
            $('.detail-btn').html('<span class="hint-group">CHỈ CÒN 1 ĐỘI MỚI ĐƯỢC MỞ THÍNH</span>')
            if (e.data.counts) {
                updateTeamBarCounts(e.data.counts, myTeamCache, e.data.aliveTeams, e.data.maxCounts);
            }
        }
    } else if (e.data.action == 'delete') {
        clearInterval(timecount[e.data.id]);
        var elslasud = document.querySelector("#" + e.data.id);
        if (elslasud) {
            elslasud.style.filter = "grayscale(100%)";
        }
        var countdown = document.querySelector("#" + e.data.id + " .air-warp .detail .time");
        if (countdown) {
            countdown.innerHTML = "<span>Đã kết thúc</span>"
        }
    } else if (e.data.action == 'gettime') {
        $.post("https://" + resourceName + "/settime", JSON.stringify({
            time: timeset,
            fate: fate,
            eventid: eventid,
            airid: airid,
            picid: picid,
            status: statust
        }), 'json');
    } else if (e.data.action == 'delaybox') {
        sound = e.data.SoundList
        soundname = sound.airdrop
        sounduse = e.data.Sound.enable
        soundvolume = e.data.Sound.volume

        airlist2(e.data.data, e.data.Locale)
    } else if (e.data.action == 'setplayer') {
        let item = e.data
        if (item.enable) {
            $('#' + item.id + ' .player').html(item.Locale.airdrop.joined.replace('%s', item.player).replace('%s', item.max));
        } else {
            $('#' + item.id + ' .player').html('.');
        }
    } else if (e.data.action == 'open') {
        sound = e.data.SoundList
        list = [];
        playSound(sound.openmenu, 0.5);
        pathimg = e.data.path
        boxSet = e.data.listbox
        if (e.data.admin) {
            $('.adminbtn').css("opacity", 1);
            $('.adminbtn').css("pointer-events", "auto");
        } else {
            $('.adminbtn').css("opacity", 0);
            $('.adminbtn').css("pointer-events", "none");
        }
        var itemItem = $(`<div class="warp">
                    <div class="warp-warp">
                        <div class="warp-img"></div>
                        <div class="warp-detail">
                            <div class="warp-title">HÒM THÍNH NGƯỜI DÂN</div>
                            <div class="warp-text">Sẽ bắt đầu sau <span class="time-w" style="color: #47bbe6;">1:00</span></div>
                            <div class="warp-time">
                                <div class="warp-time-detail">Chỉ dành cho người dân tham gia</div>
                                <div class="time-list"><span>10:00</span></div>
                                <div class="time-next"></div>
                            </div>
                        </div>
                        <div class="warp-btn"></div>
                    </div>
                </div>`)

        $('.warp-list').html('')

        $.each(e.data.box, function(index, item) {
            let eid = 'event' + index + "t"
            let statusLabel = statustxt[item.id] || 'Sẽ bắt đầu sau'
            $('.warp-text', itemItem).html(statusLabel + ' <span class="time-w" style="color: #47bbe6;">--:--</span>')
            $('.time-w', itemItem).attr('id', eid);
            $('.warp-title', itemItem).html(item.txt);
            $('.warp-time-detail', itemItem).html(item.deatail);
            $('.warp-img', itemItem).css("background-image", "url(../html/assets/img/" + item.img + ".png)");

            itemItem.attr('data-action', 'join');
            itemItem.attr('data-index', item.id);
            itemItem.attr('data-canwarp', item.canwarp);
            itemItem.attr('data-canview', item.canview);
            itemItem.attr('data-player_count', item.player_count);
            itemItem.attr('data-player_limit_count', item.player_limit_count);
            itemItem.attr('data-joined', item.join);
            itemItem.attr('data-eid', 'event' + index);
            itemItem.attr('data-boxid', item.item);

            if (item.isend) {
                itemItem.css('filter', 'grayscale(100%)');
            } else {
                itemItem.css('filter', 'none');
            }

            const timeListElement = $('.time-list', itemItem);
            timeListElement.html('');

            $.each(item.timelist, function(index2, item2) {
                timeListElement.append(`<span>${item2}</span>`);
            });
            $('.warp-list').append(itemItem[0].outerHTML + '\n')
        })
        $(".con2").show();
    } else if (e.data.action == 'end') {
        stopMatchCountdown();
        $(".con").hide();
    }
})

$('.warp-list').on('click', '.warp-btn', function() {
    playSound(sound.click, 0.5);
    var item = $(this).closest('.warp');
    var index = item.attr('data-index');
    var player = item.attr('data-player_count');
    var max = item.attr('data-player_limit_count');
    let eid = item.attr('data-eid')
    let canwarp = item.attr('data-canwarp')
    let canview = item.attr('data-canview')
    let boxid = item.attr('data-boxid')
    let joined = item.attr('data-joined')
    $('.time-d').attr("id", eid + 's');
    $('.detail-warp').show()
    $('.warp').removeClass('active')
    item.addClass('active')
    selectW = boxid

    if (canwarp == 'true') {
        $('.btn-w span').html('DỊCH CHUYỂN');
        typeselect = 'warp'
    } else {
        $('.btn-w span').html('ĐÁNH DẤU');
        typeselect = 'mark'
    }

    if (joined == 'false') {
        typeselect = 'leave'
        $('.btn-w span').html('RỜI KHỎI');
    } else if (fate[index] == 3 && joined == 'true') {
        $('.btn-w span').html('QUAN SÁT');
        if (canview == 'true') {
            typeselect = 'view'
        }
    }

    let statusLabel = statustxt[index] || 'Sẽ bắt đầu sau'
    $('.detail-warp-box-title').html(statusLabel + ' <span class="time-d" id="' + eid + 's" style="color: #47bbe6;">--:--</span>');

    $('.con2').css('width', 'calc(var(--px-to-vh) * 1942)');
    $('.con2-w').css('width', 'calc(var(--px-to-vh) * 1848.06)');
    $('.detail-warp-box-player').html(`<span>Người tham gia: ${player}/${max}</span>`)

    $.post("https://" + resourceName + "/getbox", JSON.stringify({ id: boxid }), async (items) => {
        var itemItem = $(`<div class="box-item">
                        <div class="box-amount">x1</div>
                        <div class="box-name">Vật phẩm</div>
                   </div>`)

        $('.detail-warp-box-items').html('')
        $('.detail-warp-name').html(items.box_name)

        $.each(items.rewards, function(index, item) {
            itemItem.css("background-image", 'url(' + pathimg + item.name + ".png)");
            $('.box-amount', itemItem).html('x' + item.count);
            $('.box-name', itemItem).html(item.label || item.name);

            $('.detail-warp-box-items').append(itemItem[0].outerHTML + '\n')
        })
    }, 'json');
});

$('.btn-w').on('click', function() {
    playSound(sound.click, 0.5);
    if (typeselect == 'warp') {
        $.post("https://" + resourceName + "/join", JSON.stringify({ id: selectW }), 'json');
    } else if (typeselect == 'view') {
        $.post("https://" + resourceName + "/view", JSON.stringify({ id: selectW }), 'json');
    } else if (typeselect == 'leave') {
        $.post("https://" + resourceName + "/leave", JSON.stringify({ id: selectW }), 'json');
    } else {
        $.post("https://" + resourceName + "/mark", JSON.stringify({ id: selectW }), 'json');
    }

    Close()
});

function airlist(itemSet, Locale) {
    var itemItem = $(`<div class="airw">
                <div class="air-item">
                    <div class="air-warp">
                        <div class="item-name">Băng Đảng</div>
                        <div class="item-img"></div>
                        <div class="detail">
                            <div class="time"><span>10:00</span></div>
                        </div>
                        <div class="line"></div>
                    </div>
                </div>
            </div>`)

    $('.airdorplist').html('')
    $.each(itemSet, function(index, item) {
        let eid = 'event' + index
        let aid = 'air' + index
        let pid = 'time' + index
        eventid[item.id] = eid
        airid[item.id] = aid
        picid[item.id] = pid

        $('.air-item', itemItem).attr('id', eid);
        $('.item-name', itemItem).html(item.txt);
        $('.time', itemItem).attr('id', pid);
        $('.item-img', itemItem).css("background-image", "url(../html/assets/img/" + item.img + ".png)");

        if (item.player_limit_enable && Locale) {
            $('.player', itemItem).html(Locale.airdrop.joined.replace('%s', item.player_count).replace('%s', item.player_limit_count));
        } else {
            $('.player', itemItem).html('.');
        }

        $('.airdorplist').append(itemItem[0].outerHTML + '\n')
        UseEffect(item, eid, aid, pid)
    })
}

function sleep(ms) {
    return new Promise((resolve => {
        setTimeout(resolve, ms)
    }))
}

function numberWithCommas(x) {
    return x.toString().replace(/\B(?=(\d{3})+(?!\d))/g, ",");
}

function add() {
    if (!selectbox || !typetbox) return;
    let typebox = ''
    if (typetbox == 'pos') {
        typebox = 'Thả theo tọa độ đã cài đặt'
    } else if (typetbox == 'thispos') {
        typebox = 'Thả tại vị trí đang đứng'
    }
    let div = `<div class="airdorp-item">
                    <div class="airdorp-item-icon"></div>
                    <div class="airdorp-item-name">${namebox}</div>
                    <div class="airdorp-item-type">${typebox}</div>
                    <div class="airdorp-item-btn" onclick="remove(event, '${selectbox}')"><span class="m-icon">-</span></div>
                </div>`
    $('.airdorpall').append(div);
    $('#check1').prop('checked', false);
    $('#check2').prop('checked', false);
    selected.textContent = 'Chọn hòm thính'

    const airdrop = {
        id: selectbox,
        name: namebox,
        type: typetbox,
    };

    list.push(airdrop);
    selectbox = '';
    namebox = '';
    typetbox = '';
}

function remove(event, id) {
    list = list.filter(item => item.id !== id);
    $(event.target).closest('.airdorp-item').remove();
}

function action() {
    if (list.length === 0) return;
    $.post("https://" + resourceName + "/createBox", JSON.stringify({ items: list }), 'json');
    playSound(sound.click, 0.5);
    Close()
}

function Close() {
    $.post('https://' + resourceName + '/Exit', JSON.stringify({}))
    $('.detail-warp').hide()
    $('.con2').hide()
    $('.con2').css('width', 'calc(var(--px-to-vh) * 1110)');
    $('.con2-w').css('width', 'calc(var(--px-to-vh) * 1010)');
    $('.admincon').hide()
}

function openAdmin() {
    $('.admincon').show()
    selected.textContent = 'Chọn hòm thính'
    $('.dropdown-options').html('')
    $('.airdorpall').html('')

    let isArr = Array.isArray(boxSet);
    $.each(boxSet, function(index, item) {
        if (!item) return;
        let boxKey = isArr ? (index + 1) : index;
        let div2 = `<div class="dropdown-item" data-gg="${boxKey}">${item.box_name}</div>`
        $('.dropdown-options').append(div2);
    })

    let items = document.querySelectorAll('.dropdown-item');
    items.forEach(item => {
        item.addEventListener('click', () => {
            const dataGg = item.dataset.gg;
            selectbox = dataGg
            namebox = item.textContent
            selected.textContent = item.textContent;
            options.classList.remove('show');
        });
    });
}

function handleChange1(event) {
    if (event.target.checked) {
        $('#check2').prop('checked', false);
        typetbox = 'pos'
    } else {
        typetbox = ''
    }
}

function handleChange2(event) {
    if (event.target.checked) {
        $('#check1').prop('checked', false);
        typetbox = 'thispos'
    } else {
        typetbox = ''
    }
}

function updateClock() {
    const now = new Date();
    const hours = String(now.getHours()).padStart(2, '0');
    const minutes = String(now.getMinutes()).padStart(2, '0');
    const seconds = String(now.getSeconds()).padStart(2, '0');
    const timeString = `${hours}:${minutes}:${seconds}`;
    $('.admin-time').html('Thời gian: ' + timeString)
}
setInterval(updateClock, 1000);

async function UseEffect(airList, eid, aid, pid) {
    fate[airList.id] = 1
    statust[airList.id] = 'WAITING'
    statustxt[airList.id] = 'Sẽ bắt đầu sau'
    if (sounduse) {
        playSound(soundname, soundvolume);
    }

    $.post("https://" + resourceName + "/spawnbox", JSON.stringify({
        location: airList.location,
        index: eid,
        box: airList.item
    }), 'json');
    await sleep(1000)
    UseEffect2(airList, eid, aid, pid)
}

function UseEffect2(airList, eid, aid, pid) {
    fate[airList.id] = 2
    statust[airList.id] = 'WAITING'
    statustxt[airList.id] = 'Sẽ bắt đầu sau'
    var minutes = airList.timeopen;
    var target_date = new Date().getTime() + ((minutes * 60) * 1000);
    var time_limit = ((minutes * 60) * 1000);

    setTimeout(function() {
        $.post("https://" + resourceName + "/startpick", JSON.stringify({
            index: eid
        }), 'json');

        UseEffect3(airList, eid, aid, pid)
    }, time_limit);

    var mins, seconds;
    var countdown = document.querySelector(".airw .air-item #" + pid);
    getCountdown();

    clearInterval(timecount[eid]);
    timecount[eid] = setInterval(function() { getCountdown(); }, 1000);

    function getCountdown() {
        var current_date = new Date().getTime();
        var seconds_left = (target_date - current_date) / 1000;
        var elslasud = document.querySelector("#" + eid);
        if (!elslasud || !countdown) return;
        var computedStyle = window.getComputedStyle(elslasud)
        if (computedStyle.filter === "grayscale(100%)") {
            countdown.innerHTML = '<span>Đã kết thúc</span>';
            return;
        }
        if (seconds_left >= 0) {
            timeset[airList.id] = seconds_left
            mins = pad(parseInt(seconds_left / 60));
            seconds = pad(parseInt(seconds_left % 60));
            countdown.innerHTML = "<span>" + mins + ":</span><span>" + seconds + "</span>";
        }
    }

    function pad(n) {
        return (n < 10 ? '0' : '') + n;
    }
}

async function UseEffect3(airList, eid, aid, pid) {
    fate[airList.id] = 3
    statust[airList.id] = 'READY'
    statustxt[airList.id] = 'Đang diễn ra'
    clearInterval(timecount[eid]);
    var countdown = document.querySelector(".airw .air-item #" + pid);
    if (countdown) {
        countdown.innerHTML = "<span>ĐANG DIỄN RA</span>";
    }
}

function airlist2(itemSet, Locale) {
    var itemItem = $(`
        <div class="airw">
            <div class="air-item">
                <div class="air-warp">
                    <div class="item-name">Băng Đảng</div>
                    <div class="item-img"></div>
                    <div class="detail">
                        <div class="time"><span>10:00</span></div>
                    </div>
                    <div class="line"></div>
                </div>
            </div>
        </div>`)

    let anyStarted = false;
    $.each(itemSet, function(_, item) {
        if (item.fate == 3) {
            anyStarted = true;
        }
    });

    $('.airdorplist').html('')
    if (anyStarted && !myTeamCache) {
        $('.con').hide();
    } else if (!anyStarted) {
        resetTeamBarWaiting();
        renderWaitingHintBar();
        $('.con').css('display', 'flex');
    } else {
        $('.con').css('display', 'flex');
    }
    $.each(itemSet, function(index, item) {
        let eid = 'event' + index
        let aid = 'air' + index
        let pid = 'time' + index
        eventid[item.id] = eid
        airid[item.id] = aid
        picid[item.id] = pid

        $('.air-item', itemItem).attr('id', eid);
        $('.item-name', itemItem).html(item.txt);
        $('.time', itemItem).attr('id', pid);
        $('.item-img', itemItem).css("background-image", "url(../html/assets/img/" + item.img + ".png)");

        if (item.player_limit_enable && Locale) {
            $('.player', itemItem).html(Locale.airdrop.joined.replace('%s', item.player_count).replace('%s', item.player_limit_count));
        } else {
            $('.player', itemItem).html('.');
        }

        $('.airdorplist').append(itemItem[0].outerHTML + '\n')

        if (item.fate == 1) {
            Usedely(item, eid, aid, pid)
        } else if (item.fate == 2) {
            $.post("https://" + resourceName + "/spawnbox", JSON.stringify({
                location: item.location,
                index: eid,
                box: item.item
            }), 'json');
            Usedely2(item, eid, aid, pid)
        } else if (item.fate == 3) {
            $.post("https://" + resourceName + "/spawnbox", JSON.stringify({
                location: item.location,
                index: eid,
                box: item.item
            }), 'json');

            $.post("https://" + resourceName + "/startpick", JSON.stringify({
                index: eid
            }), 'json');

            Usedely3(item, eid, aid, pid)
        }
    })
}

function Usedely(airList, eid, aid, pid) {
    fate[airList.id] = 1
    statust[airList.id] = 'WAITING'
    statustxt[airList.id] = 'Sẽ bắt đầu sau'

    if (sounduse) {
        playSound(sound.airdrop, soundvolume);
    }

    var target_date = new Date().getTime() + (airList.time * 1000);
    var time_limit = (airList.time * 1000);

    setTimeout(function() {
        $.post("https://" + resourceName + "/spawnbox", JSON.stringify({
            location: airList.location,
            index: eid,
            box: airList.item
        }), 'json');

        UseEffect2(airList, eid, aid, pid)
    }, time_limit);

    var mins, seconds;
    var countdown = document.querySelector(".airw .air-item #" + pid);
    getCountdown();

    clearInterval(timecount[eid]);
    timecount[eid] = setInterval(function() { getCountdown(); }, 1000);

    function getCountdown() {
        var current_date = new Date().getTime();
        var seconds_left = (target_date - current_date) / 1000;
        if (!countdown) return;
        if (seconds_left >= 0) {
            timeset[airList.id] = seconds_left
            mins = pad(parseInt(seconds_left / 60));
            seconds = pad(parseInt(seconds_left % 60));
            countdown.innerHTML = "<span>" + mins + ":</span><span>" + seconds + "</span>";
        }
    }

    function pad(n) {
        return (n < 10 ? '0' : '') + n;
    }
}

function Usedely2(airList, eid, aid, pid) {
    fate[airList.id] = 2
    statustxt[airList.id] = 'Sẽ bắt đầu sau'

    var target_date = new Date().getTime() + (airList.time * 1000);
    var time_limit = (airList.time * 1000);

    setTimeout(function() {
        $.post("https://" + resourceName + "/startpick", JSON.stringify({
            index: eid
        }), 'json');

        UseEffect3(airList, eid, aid, pid)
    }, time_limit);

    var mins, seconds;
    var countdown = document.querySelector(".airw .air-item #" + pid);
    getCountdown();

    clearInterval(timecount[eid]);
    timecount[eid] = setInterval(function() { getCountdown(); }, 1000);

    function getCountdown() {
        var current_date = new Date().getTime();
        var seconds_left = (target_date - current_date) / 1000;
        if (!countdown) return;
        if (seconds_left >= 0) {
            timeset[airList.id] = seconds_left
            mins = pad(parseInt(seconds_left / 60));
            seconds = pad(parseInt(seconds_left % 60));
            countdown.innerHTML = "<span>" + mins + ":</span><span>" + seconds + "</span>";
        }
    }

    function pad(n) {
        return (n < 10 ? '0' : '') + n;
    }
}

async function Usedely3(airList, eid, aid, pid) {
    fate[airList.id] = 3
    statust[airList.id] = 'READY'
    statustxt[airList.id] = 'Đang diễn ra'
    clearInterval(timecount[eid]);
    var countdown = document.querySelector(".airw .air-item #" + pid);
    if (countdown) {
        countdown.innerHTML = "<span>ĐANG DIỄN RA</span>";
    }
}

setInterval(() => {
    let elements = document.querySelectorAll(".airw");
    elements.forEach(element => {
        let airItem = element.querySelector(".air-item");
        if (!airItem) return;

        let id = airItem.id;
        let timeElement = element.querySelector(".time");

        if (timeElement) {
            let timeText = timeElement.innerText.trim();
            $('#' + id + 't').html(timeText);
            $('#' + id + 's').html(timeText);
            if (!matchLive) {
                $('#hud-waiting-timer').html(timeText);
            }
        }
    });
}, 1000);

// Tự động hiển thị chế độ test khi mở trên trình duyệt (localhost), không ảnh hưởng FiveM NUI
if (typeof window.GetParentResourceName !== 'function') {
    $(document).ready(function() {
        document.body.classList.add('is-browser-preview');

        const demoTeams = [
            { id: 1, name: 'Đội Trắng', color: '#f8fafc', count: 4, maxCount: 5 },
            { id: 2, name: 'Đội Hồng', color: '#ff5ca8', count: 3, maxCount: 5 },
            { id: 3, name: 'Đội Đen', color: '#64748b', count: 5, maxCount: 5 },
            { id: 4, name: 'Đội Xanh Dương', color: '#1e90ff', count: 2, maxCount: 5 },
        ];

        function showLivePreview() {
            window.postMessage({
                action: 'match_start',
                myTeam: 2,
                teams: demoTeams,
                aliveTeams: 4,
                matchDuration: 2425,
            }, '*');
        }

        const toolbar = $(`
            <div class="preview-toolbar">
                <button type="button" id="pv-live">4 Đội Đang Đấu (Esports HUD)</button>
                <button type="button" id="pv-dead">Test Loại 2 Đội (Còn 2 Đội)</button>
                <button type="button" id="pv-win">Test Còn 1 Đội (Mở Thính!)</button>
                <button type="button" id="pv-wait">Khung Chờ (Chưa bấm O)</button>
                <button type="button" id="pv-joined">Khung Chờ (Đã bấm O)</button>
            </div>
        `);
        $('body').append(toolbar);

        $('#pv-live').on('click', showLivePreview);
        $('#pv-dead').on('click', function() {
            showLivePreview();
            setTimeout(() => {
                window.postMessage({
                    action: 'update_teams',
                    counts: { 1: 0, 2: 3, 3: 0, 4: 2 },
                    aliveTeams: 2,
                }, '*');
            }, 30);
        });
        $('#pv-win').on('click', function() {
            showLivePreview();
            setTimeout(() => {
                window.postMessage({
                    action: 'update_teams',
                    counts: { 1: 0, 2: 3, 3: 0, 4: 0 },
                    aliveTeams: 1,
                    winningTeam: 2,
                }, '*');
            }, 30);
        });
        $('#pv-wait').on('click', function() {
            resetTeamBarWaiting();
            renderWaitingHintBar();
            $('#hud-waiting-timer').text('01:00');
            $('.con').css('display', 'flex');
        });
        $('#pv-joined').on('click', function() {
            resetTeamBarWaiting();
            $('#hud-waiting-timer').text('00:42');
            $('.con').css('display', 'flex');
            window.postMessage({ action: 'joined_waiting' }, '*');
        });

        showLivePreview();
    });
}
