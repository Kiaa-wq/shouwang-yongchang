do
    local random=run.waveRandom
    local samples,maxFoes,maxShots,maxDrops={},0,0,0
    local heaps={}
    local simulated=0
    for pass=1,12 do
        reset(2,true)
        run.waveRandom=function() return .77 end
        run:startWave(101);field.enterMap(run.plan.map)
        run.survival.shield=1e8
        local state=run.survivalView
        p.w=6
        for frame=1,3000 do
            if frame%40==1 then
                for i=1,24 do state:drop((i%4)+1,p.x+100+(i%5)*20) end
            end
            if frame%35==1 and foes[1] and p.state=="idle" then
                p.dir=foes[1].x>=p.x and 1 or -1;key("j")
            end
            if frame%130==0 then p.x=run.plan.map.start end
            local start=D.App.runningTime
            update(1/120);update(1/120);render(1/60)
            if frame%6==0 then samples[#samples+1]=1000*(D.App.runningTime-start) end
            pick()
            maxFoes=math.max(maxFoes,#foes)
            maxShots=math.max(maxShots,#shots)
            maxDrops=math.max(maxDrops,#state.drops)
            assert(#foes<=4 and #state.drops<=24 and p.hp>0)
        end
        simulated=simulated+run.stats.elapsed
        reset(2,true)
        assert(run.kills==0 and #foes==0 and #shots==0 and #fallenRaiders==0 and #state.drops==0)
        collectgarbage("collect");heaps[pass]=collectgarbage("count")
    end
    run.waveRandom=random
    table.sort(samples)
    print(("ENDLESS: STRESS wave=101 passes=12 sim_s=%.1f samples=%d cpu_p50_ms=%.3f cpu_p95_ms=%.3f cpu_p99_ms=%.3f peak_foes=%d shots=%d drops=%d lua_kib_after_reset_first=%.0f last=%.0f")
        :format(simulated,#samples,samples[#samples//2],samples[math.ceil(#samples*.95)],samples[math.ceil(#samples*.99)],maxFoes,maxShots,maxDrops,heaps[1],heaps[#heaps]))
end
